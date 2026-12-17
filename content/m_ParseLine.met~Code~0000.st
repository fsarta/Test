(* Method: FB_SP_DrvAscii.m_ParseLine *)

m_ParseLine  := FALSE;
m_bLineValid := FALSE;

iCR  := FIND(m_sPend, '$R');
iLF  := FIND(m_sPend, '$N');
iPos := INT#0;
IF (iCR > INT#0) AND (iLF > INT#0) THEN
    IF iCR < iLF THEN
        iPos := iCR;
    ELSE
        iPos := iLF;
    END_IF
ELSIF iCR > INT#0 THEN
    iPos := iCR;
ELSIF iLF > INT#0 THEN
    iPos := iLF;
END_IF

IF iPos <= INT#0 THEN
    RETURN;
END_IF

IF iPos > INT#1 THEN
    sLine := LEFT(m_sPend, iPos - INT#1);
ELSE
    sLine := '';
END_IF

iLen := LEN(m_sPend);
IF iLen > iPos THEN
    m_sPend := RIGHT(m_sPend, iLen - iPos);
ELSE
    m_sPend := '';
END_IF
m_ParseLine := TRUE;

sTrim := LEFT(TRIM_WHITESPACE(sLine), INT#128);
IF LEN(sTrim) = INT#0 THEN
    RETURN;
END_IF
IF (LEN(stCfg.sEndTok) > INT#0) AND (sTrim = stCfg.sEndTok) THEN
    m_bEndSeen := TRUE;
    RETURN;
END_IF
IF (m_iCnt >= stCfg.uiMaxItems) OR (m_iCnt >= c_uiVisMax) THEN
    RETURN;
END_IF

IF THIS.m_ParseFields(sTrim) THEN
    m_iCnt           := m_iCnt + UINT#1;
    m_astIt[m_iCnt]  := m_stNew;
    m_bLineValid     := TRUE;
END_IF
