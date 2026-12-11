------------------------------ MODULE MCAlerts ------------------------------
(* The bounds TLC checks: two alerts, the second inside the first one's retention, so a clock set
   back or a sleep can reach either. *)
EXTENDS Alerts

MCAlerts == {"fajr", "asr"}
MCFireAt == [a \in MCAlerts |-> IF a = "fajr" THEN 3 ELSE 6]
=============================================================================
