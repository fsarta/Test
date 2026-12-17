(* Method: FB_SP_DrvAscii.Configure *)

Configure := ET_SP_RetCode#Done;

IF LEN(stIn.sDelim) = INT#0 THEN
    Configure := ET_SP_RetCode#ErrParam;
ELSIF (stIn.uiIdxType < UINT#1) OR (stIn.uiIdxX < UINT#1) OR (stIn.uiIdxY < UINT#1)
      OR (stIn.uiIdxTh < UINT#1) OR (stIn.uiIdxScore < UINT#1) THEN
    Configure := ET_SP_RetCode#ErrParam;
ELSIF (stIn.uiPort = UINT#0) OR (LEN(stIn.sIp) = INT#0) THEN
    Configure := ET_SP_RetCode#ErrParam;
ELSIF (stIn.uiMaxItems = UINT#0) OR (stIn.uiMaxItems > c_uiVisMax) THEN
    Configure := ET_SP_RetCode#ErrRange;
ELSE
    stCfg    := stIn;
    m_bCfgOk := TRUE;
END_IF
