(* Method: FB_SP_ToolCtl.AbortAll *)

AbortAll := TRUE;
m_eOp    := SINT#0;
m_bSync  := FALSE;
FOR i := SINT#1 TO c_siTools DO
    IF m_astCfg[i].bUsed THEN
        THIS.WritePick(i, FALSE);
        THIS.WritePlace(i, FALSE);
        astStat[i].bGripping := FALSE;
    END_IF
END_FOR
