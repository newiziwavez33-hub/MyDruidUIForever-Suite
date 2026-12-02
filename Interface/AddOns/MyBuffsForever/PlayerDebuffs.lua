local _, MBF = ...

MBF.PlayerDebuffs = MBF.PanelBase:Create({
    key = "playerDebuffs",
    title = MBF.L.PANEL_PLAYER_DEBUFFS,
    unit = "player",
    filter = "HARMFUL",
})
