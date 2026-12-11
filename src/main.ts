import { Clock, Effect, Runtime } from "effect"
import { kemenagMonth } from "./kemenag.ts"
import {
  addDays,
  clock,
  computeDay,
  countdown,
  type DaySchedule,
  hijri,
  label,
  localDate,
  nextPrayer,
  PRAYERS,
} from "./schedule.ts"

const CITY = { name: "Malang", kemenagId: "1634", latitude: -7.9666, longitude: 112.6326, utcOffset: "+07:00" }

const months = new Map<string, ReadonlyArray<DaySchedule>>()

const monthOf = Effect.fn("App.month")(function* (month: string) {
  const hit = months.get(month)
  if (hit) return hit
  const days = yield* kemenagMonth(CITY.kemenagId, month, CITY.utcOffset).pipe(
    Effect.catch((e) =>
      Effect.logWarning(`Kemenag unavailable (${e.message}); using local calculation`).pipe(Effect.as(undefined)),
    ),
  )
  // Only official data is memoized, so the next day change retries the network.
  if (days) months.set(month, days)
  return days ?? []
})

const dayOf = Effect.fn("App.day")(function* (iso: string) {
  const official = (yield* monthOf(iso.slice(0, 7))).find((d) => d.date === iso)
  return official ?? computeDay(iso, CITY)
})

const loadDays = (today: string) => Effect.all([dayOf(today), dayOf(addDays(today, 1))])

const render = (now: Date, days: ReadonlyArray<DaySchedule>) => {
  const next = nextPrayer(days, now)
  const today = days[0]!
  const h = hijri(now, CITY.utcOffset)
  return {
    title: next ? `${label(next.prayer, next.at, CITY.utcOffset)} ${countdown(now, next.at)}` : "—",
    header: { day: h.day, month: h.month, year: `${h.year}h` },
    rows: PRAYERS.map((p) => ({
      name: label(p, today.times[p], CITY.utcOffset),
      time: clock(today.times[p], CITY.utcOffset),
      next: next?.prayer === p && next.at === today.times[p],
    })),
    footer: `${CITY.name} · ${today.source === "kemenag" ? "Kemenag RI" : "calculated"}`,
    at: next?.at.toISOString() ?? "",
  }
}

// STATUS_ITEM_HOST swaps the Swift host, e.g. `cat` to run headless in scripts/score.
// `-` writes frames to stdout: the packaged app's host is the parent and reads them.
const hostPath = process.env.STATUS_ITEM_HOST ?? `${import.meta.dir}/../bin/status-item`
const writeLine = hostPath === "-" ? writeStdout() : spawnHost(hostPath)

function writeStdout() {
  // A closed pipe means the host is gone, so the core goes too.
  process.stdout.on("error", () => process.exit(0))
  return (line: string) => void process.stdout.write(line)
}

function spawnHost(path: string) {
  const host = Bun.spawn([path], { stdin: "pipe", stdout: "inherit", stderr: "inherit" })
  host.exited.then((code) => process.exit(code))
  return (line: string) => {
    host.stdin.write(line)
    host.stdin.flush()
  }
}

const send = (msg: unknown) => Effect.sync(() => writeLine(`${JSON.stringify(msg)}\n`))

const program = Effect.gen(function* () {
  let loadedFor = ""
  let days: ReadonlyArray<DaySchedule> = []
  while (true) {
    // Read the clock once per tick; everything below derives from this one value.
    const nowMs = yield* Clock.currentTimeMillis
    const now = new Date(nowMs)
    const today = localDate(now, CITY.utcOffset).iso
    if (today !== loadedFor) {
      days = yield* loadDays(today)
      loadedFor = today
    }
    const frame = render(now, days)
    yield* send(frame)
    if (process.env.TRACE) console.error(`${now.toISOString()} ${frame.title} ${frame.at} [${frame.footer}]`)
    // Sleep to the next wall-clock second instead of a fixed interval, so lag never accumulates
    // and the display is correct within one tick after the Mac wakes.
    const after = yield* Clock.currentTimeMillis
    yield* Effect.sleep(1000 - (after % 1000) + 2)
  }
})

// runMain logs a crash and exits with its code, so a dead core never leaves a frozen menubar.
const runMain = Runtime.makeRunMain(({ fiber, teardown }) =>
  fiber.addObserver((exit) => teardown(exit, (code) => process.exit(code))),
)
runMain(program)
