(* Method: FB_SP_ToolCtl.HoldingOf *)

HoldingOf := FALSE;
IF (iTool >= SINT#1) AND (iTool <= c_siTools) THEN
    HoldingOf := astStat[iTool].bHolding;
END_IF
