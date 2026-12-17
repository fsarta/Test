(* Method: FB_SP_ToolCtl.FbkCup *)

FbkCup := FALSE;
uiCh   := UINT#0;
IF (iTool >= SINT#1) AND (iTool <= c_siTools) THEN
    IF (iCup >= SINT#1) AND (iCup <= c_siCups) THEN
        uiCh := m_astCfg[iTool].auiCupFbkCh[iCup];
    END_IF
END_IF

IF uiCh = UINT#0 THEN
    uiCh := THIS.ChFbk(iTool);
END_IF
IF (uiCh >= UINT#1) AND (uiCh <= c_uiIoChMax) THEN
    FbkCup := abToolFbkIn[uiCh];
END_IF
