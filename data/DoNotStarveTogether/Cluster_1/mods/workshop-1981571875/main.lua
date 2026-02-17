local URL = GetModConfigData("URL")

if not URL then
	print("[Warning] You need to set your discord URL for this mod to work!")
	return 
end

local menv = env
GLOBAL.setfenv(1, GLOBAL)

local TEMPLATES = require("widgets/redux/templates")

-- Fox: It'd be much more elegant if we got the length of the string and change the position of the button dynamicly depending on it
-- but I'm too lazy for that
local POSITIONS = {
	WaitingPanel = Vector3(40, 310, 0),
	CharacterSelectPanel = Vector3(-50, 310, 0),
	LoadoutPanel = Vector3(-130, 310, 0),
}

local function UpdatePosition(self)
	if POSITIONS[self.panel.name] then
		if not self.discord_btn then
			self.discord_btn = self.root:AddChild(TEMPLATES.IconButton("images/discord_btn.xml", "discord_btn.tex", nil, false, false, 
				function()
					VisitURL(URL)
				end)
			)
		end
		print("POSITIONS[self.panel.name]", self.panel.name, POSITIONS[self.panel.name])
		self.discord_btn:SetPosition(POSITIONS[self.panel.name])
		self.discord_btn:SetScale(0.85)
		self.discord_btn.icon:SetScale(0.13)
	end
end

menv.AddClassPostConstruct("screens/redux/lobbyscreen", function(self)
	local _ToNextPanel = self.ToNextPanel
	
	self.ToNextPanel = function(self, ...)
		_ToNextPanel(self, ...)
		UpdatePosition(self)
	end
	
	self.inst:DoTaskInTime(0, function() UpdatePosition(self) end)
end)