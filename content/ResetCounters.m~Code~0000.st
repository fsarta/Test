(* Method: FB_SP_ToolCtl.ResetCounters *)

ResetCounters := TRUE;
FOR i := SINT#1 TO c_siTools DO
    astStat[i].udiPicks  := UDINT#0;
    astStat[i].udiPlaces := UDINT#0;
END_FOR
