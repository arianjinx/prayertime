------------------------------- MODULE Alerts -------------------------------
(* When an adhan, notice or reminder sounds. Mirrors AlertBook.take and nextWake
   in apps/app/Sources/PrayerCore/Alerts.swift, and the tick, wake, clock-change and settings paths in
   apps/app/Sources/PrayerTime/App.swift. The app ticks synchronously in every handler, so no outside
   step (sleep, clock change, toggle, screens) happens while a tick is due: Settled guards them. One step of Tick is one call of Controller.tick(). Time is in
   whole steps; Window and Retention are AlertBook.window and AlertBook.retention scaled down. *)
EXTENDS Naturals, FiniteSets

CONSTANTS Alerts, FireAt, Window, Retention, MaxTime, MaxSleep, MaxSetBack, Arming

None == MaxTime + 100

VARIABLES
  now,        \* the wall clock
  wake,       \* the timer's fire date, from nextWake
  running,    \* the app process is alive
  awake,      \* the Mac is awake
  countdown,  \* a seconds countdown is visible (screens lit, display = countdown)
  enabled,    \* alerts the settings ask for (plan)
  armed,      \* AlertBook: alerts planned at a tick before their time
  fired,      \* AlertBook: alert -> its fire time, while held for Retention
  \* Ghosts: what the user saw, kept apart from the code's own state.
  sounded,    \* alert -> times it sounded in this run of the app, counted up to 2
  lastLate,   \* how late the last sound was, from its FireAt
  onBefore,   \* the alert was on, with the app running, at a moment before its time
  sleptPast,  \* the Mac slept through the alert's whole window
  rewound     \* the clock went back before the alert after AlertBook had forgotten it

vars == <<now, wake, running, awake, countdown, enabled, armed, fired, sounded, lastLate, onBefore, sleptPast, rewound>>

Due(t, a) == FireAt[a] <= t /\ t <= FireAt[a] + Window

\* nextWake: every step while a countdown shows, else the next unfired alert, else the horizon.
Future(t) == {FireAt[a] : a \in {b \in enabled : fired[b] = None /\ FireAt[b] > t}}
NextWake(t) == IF countdown THEN t + 1
               ELSE IF Future(t) = {} THEN MaxTime ELSE CHOOSE m \in Future(t) : \A x \in Future(t) : m <= x

MarkOn(t, on, run) == [a \in Alerts |-> IF a \in on /\ run /\ t < FireAt[a] THEN TRUE
                                         ELSE IF a \notin on \/ ~run THEN FALSE ELSE onBefore[a]]

Settled == running /\ awake => now < wake

Init ==
  /\ now = 0 /\ wake = 0 /\ running = TRUE /\ awake = TRUE /\ countdown \in BOOLEAN
  /\ enabled \in SUBSET Alerts
  /\ armed = {} /\ fired = [a \in Alerts |-> None]
  /\ sounded = [a \in Alerts |-> 0] /\ lastLate = 0
  /\ onBefore = [a \in Alerts |-> a \in enabled /\ 0 < FireAt[a]]
  /\ sleptPast = [a \in Alerts |-> FALSE]
  /\ rewound = [a \in Alerts |-> FALSE]

\* Controller.tick(): AlertBook.take, then the timer is set to nextWake.
Tick ==
  /\ running /\ awake /\ now >= wake
  /\ LET due == {a \in enabled : (Arming => a \in armed) /\ fired[a] = None /\ Due(now, a)}
         kept == [a \in Alerts |-> IF a \in due THEN FireAt[a]
                                   ELSE IF fired[a] # None /\ now - fired[a] <= Retention THEN fired[a] ELSE None]
     IN /\ fired' = kept
        /\ sounded' = [a \in Alerts |-> IF a \in due /\ sounded[a] < 2 THEN sounded[a] + 1 ELSE sounded[a]]
        /\ lastLate' = IF due = {} THEN lastLate ELSE CHOOSE l \in {now - FireAt[a] : a \in due} : TRUE
        /\ armed' = {a \in enabled : a \in armed \/ FireAt[a] > now}
        /\ wake' = LET w == {FireAt[a] : a \in {b \in enabled : kept[b] = None /\ FireAt[b] > now}}
                   IN IF countdown THEN now + 1 ELSE IF w = {} THEN MaxTime ELSE CHOOSE m \in w : \A x \in w : m <= x
  /\ UNCHANGED <<now, running, awake, countdown, enabled, onBefore, sleptPast, rewound>>

\* The clock moves on while the app waits for its timer.
Pass ==
  /\ now < MaxTime /\ (running /\ awake => now < wake)
  /\ now' = now + 1
  /\ onBefore' = MarkOn(now + 1, enabled, running)
  /\ UNCHANGED <<wake, running, awake, countdown, enabled, armed, fired, sounded, lastLate, sleptPast, rewound>>

\* The Mac sleeps and the clock jumps on; NSWorkspace.didWakeNotification ticks at once.
Sleep ==
  /\ awake /\ Settled /\ \E d \in 1..MaxSleep :
       /\ now + d <= MaxTime
       /\ now' = now + d
       /\ sleptPast' = [a \in Alerts |-> sleptPast[a] \/ (now <= FireAt[a] + Window /\ FireAt[a] + Window < now + d)]
  /\ wake' = now'
  /\ onBefore' = MarkOn(now', enabled, running)
  /\ UNCHANGED <<running, awake, countdown, enabled, armed, fired, sounded, lastLate, rewound>>

\* The user sets the clock back; NSSystemClockDidChange ticks at once.
SetBack ==
  /\ Settled /\ \E d \in 1..MaxSetBack : d <= now /\ now' = now - d
  /\ wake' = now'
  /\ onBefore' = MarkOn(now', enabled, running)
  /\ rewound' = [a \in Alerts |-> rewound[a] \/ (sounded[a] >= 1 /\ fired[a] = None /\ now' <= FireAt[a] + Window)]
  /\ UNCHANGED <<running, awake, countdown, enabled, armed, fired, sounded, lastLate, sleptPast>>

\* An alert is switched on or off in Settings; save() ticks at once.
Toggle ==
  /\ running /\ Settled
  /\ \E a \in Alerts : enabled' = IF a \in enabled THEN enabled \ {a} ELSE enabled \cup {a}
  /\ wake' = now
  /\ onBefore' = MarkOn(now, enabled', running)
  /\ UNCHANGED <<now, running, awake, countdown, armed, fired, sounded, lastLate, sleptPast, rewound>>

\* The screens sleep or wake, or the display switches between countdown and time.
Screens ==
  /\ Settled /\ countdown' = ~countdown /\ wake' = now
  /\ UNCHANGED <<now, running, awake, enabled, armed, fired, sounded, lastLate, onBefore, sleptPast, rewound>>

\* The app quits, or starts again with an empty AlertBook.
Quit ==
  /\ running /\ running' = FALSE
  /\ onBefore' = [a \in Alerts |-> FALSE]
  /\ UNCHANGED <<now, wake, awake, countdown, enabled, armed, fired, sounded, lastLate, sleptPast, rewound>>

Launch ==
  /\ ~running /\ running' = TRUE /\ wake' = now
  /\ armed' = {} /\ fired' = [a \in Alerts |-> None] /\ sounded' = [a \in Alerts |-> 0]
  /\ onBefore' = MarkOn(now, enabled, TRUE)
  /\ UNCHANGED <<now, awake, countdown, enabled, lastLate, sleptPast, rewound>>

Done == now = MaxTime /\ UNCHANGED vars

Next == Tick \/ Pass \/ Sleep \/ SetBack \/ Toggle \/ Screens \/ Quit \/ Launch \/ Done

Spec == Init /\ [][Next]_vars

\* An alert sounds at most once in one run of the app, unless the clock was set back before it
\* after AlertBook forgot it (more than Retention after it sounded): then that prayer comes again.
AtMostOnce == \A a \in Alerts : sounded[a] <= 1 \/ rewound[a]

\* An alert sounds at its time or within Window after it, never before and never later.
NeverLate == lastLate >= 0 /\ lastLate <= Window

\* Switching an alert on after its time, or starting the app after it, never sets it off.
NoSurprise == \A a \in Alerts : sounded'[a] > sounded[a] => onBefore[a]
NoSurpriseAction == [][NoSurprise]_vars

\* An alert that was on before its time sounds once its window ends, unless the Mac slept
\* through the whole window, the app was not running, or it was switched off.
NoMiss == \A a \in Alerts :
  (onBefore[a] /\ running /\ a \in enabled /\ ~sleptPast[a] /\ now > FireAt[a] + Window) => sounded[a] >= 1

=============================================================================
