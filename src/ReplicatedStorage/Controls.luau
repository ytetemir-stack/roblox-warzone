-- Controls: действия с экранных кнопок телефона. Кнопки рисует TouchControls, а скрипты движения,
-- оружия и HUD подписываются на нужное действие, так что логика одна и та же, что и у клавиш.
--   aim, reload, crouch, prone, sprint, plate, grenade, swap, deploy
local UIS = game:GetService("UserInputService")

local Controls = {}

local events = {}
local function eventOf(action)
	if not events[action] then events[action] = Instance.new("BindableEvent") end
	return events[action]
end

function Controls.on(action, callback)
	return eventOf(action).Event:Connect(callback)
end

function Controls.press(action)
	eventOf(action):Fire()
end

-- играет ли человек сейчас пальцами (ноутбук с тачскрином и мышкой сюда не попадает)
function Controls.isTouch()
	return UIS.PreferredInput == Enum.PreferredInput.Touch
end

return Controls
