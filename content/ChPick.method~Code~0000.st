(* Method: FB_SP_ToolCtl.ChPick *)

IF (iTool >= SINT#1) AND (iTool <= c_siTools) THEN
    IF m_astCfg[iTool].uiPickOutCh > UINT#0 THEN
        ChPick := m_astCfg[iTool].uiPickOutCh;
        RETURN;
    END_IF
END_IF
ChPick := THIS.AutoCh(iTool);
