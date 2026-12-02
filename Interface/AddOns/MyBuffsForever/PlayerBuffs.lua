local _, MBF = ...

MBF.PlayerBuffs = MBF.PanelBase:Create({
    key = "playerBuffs",
    title = MBF.L.PANEL_PLAYER_BUFFS,
    unit = "player",
    filter = "HELPFUL",
})
