(* Method: FB_SP_ToolCtl.ChPlace *)

IF (iTool >= SINT#1) AND (iTool <= c_siTools) THEN
    IF m_astCfg[iTool].uiPlaceOutCh > UINT#0 THEN
        ChPlace := m_astCfg[iTool].uiPlaceOutCh;
        RETURN;
    END_IF
END_IF
ChPlace := THIS.AutoCh(iTool);
