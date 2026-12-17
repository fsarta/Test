(* Method: FB_SP_DrvAscii.BuildTrig *)

IF LEN(stCfg.sSendFmt) > INT#0 THEN
    iPos := FIND(stCfg.sSendFmt, '{SEQ}');
    IF iPos > INT#0 THEN
        iLen := LEN(stCfg.sSendFmt);
        IF iPos > INT#1 THEN
            sL := LEFT(stCfg.sSendFmt, iPos - INT#1);
        ELSE
            sL := '';
        END_IF
        IF iLen > (iPos + INT#4) THEN
            sRR := RIGHT(stCfg.sSendFmt, iLen - iPos - INT#4);
        ELSE
            sRR := '';
        END_IF
        m_udiSeq := m_udiSeq + UDINT#1;
        sOut     := CONCAT(sL, CONCAT(TO_STRING(m_udiSeq, '{0}'), sRR));
    ELSE
        sOut := stCfg.sSendFmt;
    END_IF
ELSE
    sOut := stCfg.sTrigStr;
END_IF
BuildTrig := CONCAT(LEFT(sOut, INT#124), CONCAT(TO_STRING(BYTE#13, '{0:C}'), TO_STRING(BYTE#10, '{0:C}')));
