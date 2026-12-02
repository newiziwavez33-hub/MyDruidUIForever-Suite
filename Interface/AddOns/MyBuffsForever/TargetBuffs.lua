local _, MBF = ...

MBF.TargetBuffs = MBF.PanelBase:Create({
    key = "targetBuffs",
    title = MBF.L.PANEL_TARGET_BUFFS,
    unit = "target",
    filter = "HELPFUL",
})
