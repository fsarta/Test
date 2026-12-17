(* Method: FB_SP_ToolCtl.ChFbk *)

IF (iTool >= SINT#1) AND (iTool <= c_siTools) THEN
    IF m_astCfg[iTool].uiFbkInCh > UINT#0 THEN
        ChFbk := m_astCfg[iTool].uiFbkInCh;
        RETURN;
    END_IF
END_IF
ChFbk := THIS.AutoCh(iTool);
