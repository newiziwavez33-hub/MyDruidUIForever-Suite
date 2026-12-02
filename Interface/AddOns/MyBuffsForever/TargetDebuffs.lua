local _, MBF = ...

MBF.TargetDebuffs = MBF.PanelBase:Create({
    key = "targetDebuffs",
    title = MBF.L.PANEL_TARGET_DEBUFFS,
    unit = "target",
    filter = "HARMFUL",
})
