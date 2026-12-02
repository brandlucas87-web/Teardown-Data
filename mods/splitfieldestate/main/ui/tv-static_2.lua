logos = {
    "tv/cam_2.jpg",
	"tv/cam_4.jpg"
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
