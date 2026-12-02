t = 0
imageRN = 1

logos = {
    "tv/cam_1.jpg",
    "tv/cam_2.jpg",
    "tv/cam_3.jpg",
    "tv/cam_4.jpg"
}

function init()
    t = 0
    imageRN = 1
end

function draw()
    UiTranslate(UiCenter(), UiMiddle())
    UiAlign("center middle")

    local nextIndex = imageRN + 1
    if nextIndex > #logos then
        nextIndex = 1
    end

    t = t + GetTimeStep()

    UiImage(logos[imageRN])

    if t > 1.5 then
        UiImage(logos[nextIndex])
    end

    if t > 5 then
        t = 0
        imageRN = nextIndex
    end
end
