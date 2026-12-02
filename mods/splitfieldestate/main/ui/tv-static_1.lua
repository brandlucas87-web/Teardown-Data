logos = {
    "tv/cam_1.jpg",
	"tv/cam_3.jpg",
}
local chosen = 0

function init()
    chosen = logos[math.random(#logos)]
end

function draw()
    UiTranslate(UiCenter(), UiMiddle())
    UiAlign("center middle")
    UiImage(chosen)
end
