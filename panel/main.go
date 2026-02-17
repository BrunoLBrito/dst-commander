package main

import (
	"bufio"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"regexp"
	"sort"
	"strings"
	"sync"
	"time"

	"github.com/gorilla/websocket"
	"github.com/shirou/gopsutil/v3/cpu"
	"github.com/shirou/gopsutil/v3/mem"
	lua "github.com/yuin/gopher-lua"
)

var upgrader = websocket.Upgrader{
	CheckOrigin: func(r *http.Request) bool { return true },
}

type Player struct {
	Name   string `json:"name"`
	UserID string `json:"userid"`
}

type Mod struct {
	ID      string `json:"id"`
	Enabled bool   `json:"enabled"`
	Title   string `json:"title"`
	Image   string `json:"image"`
	Url     string `json:"url"`
}

// Estrutura para capturar o JSON vindo do jogo
type PanelPayload struct {
	Action string          `json:"action"`
	Data   json.RawMessage `json:"data"`
}

type SystemStats struct {
	CPU     float64 `json:"cpu"`
	RAM     float64 `json:"ram"`
	RAMUsed string  `json:"ram_used"`
	Master  string  `json:"master"` // "online", "starting", "offline"
	Caves   string  `json:"caves"`  // "online", "starting", "offline"
}

var (
	currentPlayers []Player
	playersMutex   sync.Mutex
	masterModPath  = "/data/DoNotStarveTogether/Cluster_1/Master/modoverrides.lua"
	cavesModPath   = "/data/DoNotStarveTogether/Cluster_1/Caves/modoverrides.lua"
	modCache       = make(map[string]Mod)
	cacheMutex     sync.Mutex
)

func main() {
	log.Println("[SISTEMA] Iniciando Dashboard Go...")
	os.MkdirAll("./plugins", 0755)
	os.MkdirAll("./logs", 0755)

	go playerTrackerLoop()

	// Rotas Web
	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		http.ServeFile(w, r, "index.html")
	})

	http.HandleFunc("/command", handleCommand)
	http.HandleFunc("/ws/logs", handleLogs)
	http.HandleFunc("/api/players", getPlayersHandler)
	http.HandleFunc("/api/mods", getModsHandler)
	http.HandleFunc("/api/mods/toggle", toggleModHandler)
	http.HandleFunc("/api/death-logs", getDeathLogsHandler)

	// API de Plugins
	http.HandleFunc("/api/plugins", listPluginsHandler)
	http.HandleFunc("/api/plugins/read", readPluginHandler)
	http.HandleFunc("/api/plugins/save", savePluginHandler)
	http.HandleFunc("/api/plugins/inject", injectPluginHandler)

	http.HandleFunc("/api/stats", getSystemStatsHandler)

	log.Println("[SISTEMA] Dashboard online na porta 8000")
	http.ListenAndServe(":8000", nil)
}

func getSystemStatus(shard string) string {
	// 1. VERIFICAÇÃO DE PROCESSO RIGOROSA
	checkCmd := fmt.Sprintf("ps aux | grep dontstarve_dedicated_server_nullrenderer | grep -i 'shard %s' | grep -v grep", shard)
	err := exec.Command("sh", "-c", checkCmd).Run()

	if err != nil {
		return "offline"
	}

	// 2. VERIFICAÇÃO DE LOG (Janela de 10KB)
	logPath := fmt.Sprintf("/data/DoNotStarveTogether/Cluster_1/%s/server_log.txt", shard)
	file, err := os.Open(logPath)
	if err != nil {
		return "starting"
	}
	defer file.Close()

	stat, _ := file.Stat()
	size := stat.Size()

	// Lemos os últimos 10.000 caracteres (aprox 10KB)
	readSize := int64(10000)
	if size < readSize {
		readSize = size
	}
	start := size - readSize

	buf := make([]byte, readSize)
	n, _ := file.ReadAt(buf, start)
	lastPart := string(buf[:n])

	if shard == "Master" {
		// Gatilhos de Master Online:
		// "Sim paused" -> Boot finalizado esperando players
		// "Lua Memory" -> O servidor está processando ticks e imprimindo uso de memória
		// "World 1 is now connected" -> Shard conectado à rede
		if strings.Contains(lastPart, "Sim paused") ||
			strings.Contains(lastPart, "Lua Memory") ||
			strings.Contains(lastPart, "Registering master shard") ||
			strings.Contains(lastPart, "World 1 is now connected") {
			return "online"
		}
	} else {
		// Gatilhos de Caves Online:
		if strings.Contains(lastPart, "secondary shard LUA is now ready") ||
			strings.Contains(lastPart, "Lua Memory") {
			return "online"
		}
	}

	// --- LÓGICA INSPIRADA NO VOX LAUNCHER ---

	// Se o processo existe mas não achamos as strings acima, ele ainda está carregando/baixando mods
	return "starting"
}

func getSystemStatsHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	cpuPerc, _ := cpu.Percent(0, false)
	v, _ := mem.VirtualMemory()

	stats := SystemStats{
		CPU:     0,
		RAM:     v.UsedPercent,
		RAMUsed: fmt.Sprintf("%.1fGB", float64(v.Used)/1024/1024/1024),
		Master:  getSystemStatus("Master"),
		Caves:   getSystemStatus("Caves"),
	}

	if len(cpuPerc) > 0 {
		stats.CPU = cpuPerc[0]
	}

	json.NewEncoder(w).Encode(stats)
}

// --- LOGS DE MORTE (SEGURO E COMPLETO COM X, Y, Z) ---

func handleDeathPayload(rawData json.RawMessage) {
	// Estrutura espelho do que o seu Lua envia
	var d struct {
		Name   string `json:"name"`
		UserID string `json:"userid"`
		Reason string `json:"reason"`
		Day    int    `json:"day"`
		Coords struct {
			X float64 `json:"x"`
			Y float64 `json:"y"`
			Z float64 `json:"z"`
		} `json:"coords"`
	}

	if err := json.Unmarshal(rawData, &d); err != nil {
		log.Printf("[ERRO DATA MORTE] Falha ao processar JSON: %v", err)
		return
	}

	// Formatação da linha do log: [Data] Player | ID | Reason | Day | Position
	entry := fmt.Sprintf("[%s] Player: %s | ID: %s | Reason: %s | Day: %d | Position: X:%.1f, Y:%.1f, Z:%.1f\n",
		time.Now().Format("02/01/2006 15:04:05"),
		d.Name, d.UserID, d.Reason, d.Day, d.Coords.X, d.Coords.Y, d.Coords.Z)

	f, err := os.OpenFile("./logs/deaths.log", os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0666)
	if err == nil {
		f.WriteString(entry)
		f.Close()
		log.Printf("[MORTE REGISTRADA] %s morreu no dia %d", d.Name, d.Day)
	} else {
		log.Printf("[ERRO ARQUIVO LOG] %v", err)
	}
}

func getDeathLogsHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	content, err := os.ReadFile("./logs/deaths.log")
	if err != nil {
		w.Write([]byte(`[]`))
		return
	}
	lines := strings.Split(strings.TrimSpace(string(content)), "\n")
	var history []string
	for i := len(lines) - 1; i >= 0; i-- {
		if lines[i] != "" {
			history = append(history, lines[i])
			if len(history) >= 20 {
				break
			}
		}
	}
	json.NewEncoder(w).Encode(history)
}

// --- LÓGICA DE MODS (GOPHER-LUA) ---

func loadLuaTable(path string) (*lua.LState, *lua.LTable, error) {
	L := lua.NewState()
	L.OpenLibs()
	if err := L.DoFile(path); err != nil {
		L.Close()
		return nil, nil, err
	}
	ret := L.Get(-1)
	if tbl, ok := ret.(*lua.LTable); ok {
		return L, tbl, nil
	}
	L.Close()
	return nil, nil, fmt.Errorf("tabela nao encontrada")
}

func serializeTable(value lua.LValue, indent int) string {
	switch value.Type() {
	case lua.LTTable:
		tbl := value.(*lua.LTable)
		str := "{\n"
		pad := strings.Repeat("    ", indent+1)
		var keys []string
		keyMap := make(map[string]lua.LValue)
		tbl.ForEach(func(k, v lua.LValue) {
			keys = append(keys, k.String())
			keyMap[k.String()] = v
		})
		sort.Strings(keys)
		for _, k := range keys {
			str += fmt.Sprintf("%s[%q] = %s,\n", pad, k, serializeTable(keyMap[k], indent+1))
		}
		str += strings.Repeat("    ", indent) + "}"
		return str
	case lua.LTBool:
		return fmt.Sprintf("%v", lua.LVAsBool(value))
	case lua.LTNumber:
		return value.String()
	case lua.LTString:
		return fmt.Sprintf("%q", value.String())
	default:
		return "nil"
	}
}

func getModsHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	L, tbl, err := loadLuaTable(masterModPath)
	if err != nil {
		log.Printf("[ERRO LUA MODS] %v", err)
		w.Write([]byte("[]"))
		return
	}
	defer L.Close()

	// 1. Primeiro, vamos apenas descobrir quais IDs precisam de busca
	var idsToFetch []string
	reNumeric := regexp.MustCompile(`^[0-9]+$`)

	tbl.ForEach(func(key, value lua.LValue) {
		modID := key.String()
		cleanID := strings.Replace(modID, "workshop-", "", 1)

		cacheMutex.Lock()
		_, exists := modCache[modID]
		cacheMutex.Unlock()

		// Se for numérico e não estiver no cache, colocamos na lista de busca
		if !exists && reNumeric.MatchString(cleanID) {
			idsToFetch = append(idsToFetch, modID)
		}
	})

	// 2. BUSCA SÍNCRONA: Se houver algo para buscar, buscamos AGORA e esperamos terminar
	if len(idsToFetch) > 0 {
		log.Printf("[STEAM] Buscando %d novos mods antes de responder...", len(idsToFetch))
		fetchSteamMetadata(idsToFetch) // REMOVIDO O 'go', agora o código espera a Steam
	}

	// 3. Agora que o cache está populado, montamos a lista final para o JSON
	var mods []Mod
	tbl.ForEach(func(key, value lua.LValue) {
		modID := key.String()
		enabled := false
		if mtbl, ok := value.(*lua.LTable); ok {
			enabled = lua.LVAsBool(mtbl.RawGetString("enabled"))
		}

		cacheMutex.Lock()
		cached := modCache[modID]
		cacheMutex.Unlock()

		cleanID := strings.Replace(modID, "workshop-", "", 1)
		title := cached.Title

		// Fallback para nomes não numéricos ou se a Steam falhar
		if title == "" {
			title = modID
		}

		mods = append(mods, Mod{
			ID:      modID,
			Enabled: enabled,
			Title:   title,
			Image:   cached.Image,
			Url:     "https://steamcommunity.com/sharedfiles/filedetails/?id=" + cleanID,
		})
	})

	// 4. Ordenar e enviar
	sort.Slice(mods, func(i, j int) bool { return mods[i].ID < mods[j].ID })

	json.NewEncoder(w).Encode(mods)
}

func toggleModHandler(w http.ResponseWriter, r *http.Request) {
	id, status := r.FormValue("id"), r.FormValue("status") == "true"
	process := func(path string) error {
		L, tbl, err := loadLuaTable(path)
		if err != nil {
			return err
		}
		defer L.Close()
		if m, ok := tbl.RawGetString(id).(*lua.LTable); ok {
			m.RawSetString("enabled", lua.LBool(status))
			return os.WriteFile(path, []byte("return "+serializeTable(tbl, 0)), 0644)
		}
		return fmt.Errorf("mod nao encontrado")
	}
	if err := process(masterModPath); err != nil {
		http.Error(w, err.Error(), 500)
		return
	}
	_ = process(cavesModPath)
	w.Write([]byte(`{"status":"success"}`))
}

// --- PLUGINS E INJETOR ---

func listPluginsHandler(w http.ResponseWriter, r *http.Request) {
	files, _ := os.ReadDir("./plugins")
	names := []string{}
	for _, f := range files {
		if strings.HasSuffix(f.Name(), ".lua") {
			names = append(names, f.Name())
		}
	}
	json.NewEncoder(w).Encode(names)
}

func readPluginHandler(w http.ResponseWriter, r *http.Request) {
	c, err := os.ReadFile("./plugins/" + r.URL.Query().Get("name"))
	if err == nil {
		w.Write(c)
	}
}

func savePluginHandler(w http.ResponseWriter, r *http.Request) {
	os.WriteFile("./plugins/"+r.FormValue("name"), []byte(r.FormValue("content")), 0644)
}

func injectPluginHandler(w http.ResponseWriter, r *http.Request) {
	name, shard := r.FormValue("name"), r.FormValue("shard")
	content, err := os.ReadFile("./plugins/" + name)
	if err != nil {
		return
	}

	// Limpeza de comentários inteligente
	reMulti := regexp.MustCompile(`(?s)--\[\[.*?\]\]`)
	code := reMulti.ReplaceAllString(string(content), "")
	reComments := regexp.MustCompile(`("[^"\\]*(?:\\.[^"\\]*)*")|('[^'\\]*(?:\\.[^'\\]*)*')|(--.*)`)
	code = reComments.ReplaceAllStringFunc(code, func(m string) string {
		if strings.HasPrefix(m, "--") {
			return ""
		}
		return m
	})

	clean := strings.Join(strings.Fields(code), " ")
	inject := fmt.Sprintf("loadstring([==[ %s ]==])()\n", clean)

	f, err := os.OpenFile(fmt.Sprintf("/pipes/%s.pipe", shard), os.O_WRONLY|os.O_APPEND, 0666)
	if err == nil {
		f.WriteString(inject)
		f.Close()
		w.Write([]byte(`{"status":"injected"}`))
	}
}

// --- STEAM E SISTEMA ---

func fetchSteamMetadata(ids []string) {
	data := url.Values{"itemcount": {fmt.Sprintf("%d", len(ids))}}
	for i, id := range ids {
		data.Set(fmt.Sprintf("publishedfileids[%d]", i), strings.Replace(id, "workshop-", "", 1))
	}
	resp, err := http.PostForm("https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/", data)
	if err != nil {
		return
	}
	var res struct {
		Response struct {
			PublishedFileDetails []struct {
				PublishedFileID string `json:"publishedfileid"`
				Title           string `json:"title"`
				PreviewURL      string `json:"preview_url"`
				Result          int    `json:"result"`
			} `json:"publishedfiledetails"`
		} `json:"response"`
	}
	json.NewDecoder(resp.Body).Decode(&res)
	cacheMutex.Lock()
	for _, d := range res.Response.PublishedFileDetails {
		if d.Result == 1 {
			modCache["workshop-"+d.PublishedFileID] = Mod{Title: d.Title, Image: d.PreviewURL}
		}
	}
	cacheMutex.Unlock()
}

func handleLogs(w http.ResponseWriter, r *http.Request) {
	conn, _ := upgrader.Upgrade(w, r, nil)
	defer conn.Close()
	file, err := os.Open("/data/DoNotStarveTogether/Cluster_1/Master/server_log.txt")
	if err != nil {
		return
	}
	defer file.Close()
	file.Seek(0, io.SeekEnd)
	reader := bufio.NewReader(file)
	for {
		line, err := reader.ReadString('\n')
		if err != nil {
			if err == io.EOF {
				time.Sleep(500 * time.Millisecond)
				continue
			}
			break
		}
		if strings.Contains(line, "[WEB_PANEL]") {
			parts := strings.Split(line, "[WEB_PANEL] ")
			if len(parts) > 1 {
				var p PanelPayload
				if err := json.Unmarshal([]byte(parts[1]), &p); err == nil && p.Action == "PLAYER_DEATH" {
					handleDeathPayload(p.Data)
				}
			}
			continue
		}
		if strings.Contains(line, "__START_P__") {
			playersMutex.Lock()
			currentPlayers = []Player{}
			playersMutex.Unlock()
		} else if strings.Contains(line, "__P__:") {
			parts := strings.Split(strings.Split(line, "__P__:")[1], "|")
			if len(parts) == 2 {
				playersMutex.Lock()
				currentPlayers = append(currentPlayers, Player{Name: parts[0], UserID: strings.TrimSpace(parts[1])})
				playersMutex.Unlock()
			}
		} else if !strings.Contains(line, "__END_P__") {
			conn.WriteMessage(websocket.TextMessage, []byte(line))
		}
	}
}

func getPlayersHandler(w http.ResponseWriter, r *http.Request) {
	playersMutex.Lock()
	defer playersMutex.Unlock()
	json.NewEncoder(w).Encode(currentPlayers)
}

func handleCommand(w http.ResponseWriter, r *http.Request) {
	f, _ := os.OpenFile(fmt.Sprintf("/pipes/%s.pipe", r.FormValue("shard")), os.O_WRONLY|os.O_APPEND, 0666)
	if f != nil {
		f.WriteString(r.FormValue("cmd") + "\n")
		f.Close()
	}
}

func playerTrackerLoop() {
	for {
		time.Sleep(15 * time.Second)
		f, err := os.OpenFile("/pipes/master.pipe", os.O_WRONLY|os.O_APPEND, 0666)
		if err == nil {
			f.WriteString("print('__START_P__'); for i,v in ipairs(TheNet:GetClientTable()) do if v.performance==nil then print('__P__:'..v.name..'|'..v.userid) end end; print('__END_P__')\n")
			f.Close()
		}
	}
}
