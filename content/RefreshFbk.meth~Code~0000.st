(* Method: FB_SP_ToolCtl.RefreshFbk *)

RefreshFbk := TRUE;
FOR i := SINT#1 TO c_siTools DO
    IF m_astCfg[i].bUsed THEN
        uiCh := THIS.ChFbk(i);
        IF (uiCh >= UINT#1) AND (uiCh <= c_uiIoChMax) THEN
            astStat[i].bFbk := abToolFbkIn[uiCh];
        ELSE
            astStat[i].bFbk := FALSE;
        END_IF
    END_IF
END_FOR
