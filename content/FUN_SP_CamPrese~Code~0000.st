(* POU: FUN_SP_CamPreset *)

stOut := stIn;

IF iModel = SINT#-1 THEN
    stOut.eDrv := ET_SP_VisionDrv#Cognex;
    IF stOut.uiPort = UINT#0 THEN 
        stOut.uiPort := UINT#5000; 
    END_IF
ELSIF iModel = SINT#1 THEN
    stOut.eDrv := ET_SP_VisionDrv#Keyence;
    IF stOut.uiPort = UINT#0 THEN 
        stOut.uiPort := UINT#8888; 
    END_IF
ELSIF iModel = SINT#2 THEN
    stOut.eDrv := ET_SP_VisionDrv#GenericTCP;
    IF stOut.uiPort = UINT#0 THEN 
        stOut.uiPort := UINT#10001; 
    END_IF
ELSIF iModel = SINT#3 THEN
    stOut.eDrv := ET_SP_VisionDrv#Simulated;
ELSE
    FUN_SP_CamPreset := stOut;
    RETURN;
END_IF

IF stOut.tTimeout = T#0ms THEN 
    stOut.tTimeout := T#800ms; 
END_IF
udiCv := TO_UDINT(TO_DINT(stOut.tDelay));
IF udiCv = UDINT#0 THEN 
    stOut.tDelay := T#40ms; 
END_IF
IF stOut.tInterval = T#0ms THEN 
    stOut.tInterval := T#200ms; 
END_IF

IF stOut.uiMaxItems = UINT#0 THEN
    stOut.uiMaxItems := c_uiVisMax;
END_IF
IF stOut.rMinScore <= 0.0 THEN
    stOut.rMinScore := 0.5;
END_IF

stOut.bUsed      := TRUE;
FUN_SP_CamPreset := stOut;
