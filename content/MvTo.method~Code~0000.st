(* Method: FB_SP_Robot.MvTo *)

MvTo       := TRUE;
m_stTarget := stT;
m_eMv      := eKind;
m_rVel     := MAX(rVel, 1.0);
CASE ePrec OF
    ET_SP_Precision#Exact:
        m_rZone := 0.0;
    ET_SP_Precision#ZoneTight:
        m_rZone := stCfg.rZoneTight;
    ET_SP_Precision#ZoneWide:
        m_rZone := stCfg.rZoneWide;
    ELSE
        m_rZone := 0.0;
END_CASE
m_udiMvSeq := m_udiMvSeq + UDINT#1;
