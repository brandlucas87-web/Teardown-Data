local Rally = {}

function Rally.bakeMissions(toBake)
    local function add(id, file, layers)
        toBake[#toBake + 1] = {
            id = id,
            file = "expansions/rally/" .. file,
            layers = layers,
            modId = "dlc-rally",
        }
    end

    -- The default launch and the layerless Hub map share the same bake.
    add("main", "main.xml", "")
    add("main_rally", "main.xml", "rally")
    add("main_podiumlogic", "main.xml", "podiumlogic")

    -- Layerless maps and rally races are distinct variants of the same XML.
    local tracks = {
        "figureeigth", "monsterwood", "junkyard", "woodways", "driftwood",
        "frozenlake", "woocircut", "quarry",
        -- These tracks are also launched directly by the hub's quick-play controls.
        "landmark", "woo",
    }

    for _, track in ipairs(tracks) do
        add(track, track .. ".xml", "")
        add(track .. "_rally", track .. ".xml", "rally")
    end

    -- debuglevel.xml is a development track and is not baked for distribution.
end

return Rally
