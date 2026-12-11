import { Effect, Schema } from "effect"
import { mkdir } from "node:fs/promises"
import { homedir } from "node:os"
import { atLocal, type DaySchedule } from "./schedule.ts"

// Official Kemenag RI (Bimas Islam) schedule, served by api.myquran.com.
const Jadwal = Schema.Struct({
  date: Schema.String,
  subuh: Schema.String,
  terbit: Schema.String,
  dzuhur: Schema.String,
  ashar: Schema.String,
  maghrib: Schema.String,
  isya: Schema.String,
})

const MonthResponse = Schema.Struct({
  status: Schema.Literal(true),
  data: Schema.Struct({ jadwal: Schema.Array(Jadwal) }),
})

export class KemenagError extends Schema.TaggedError<KemenagError>()("KemenagError", {
  message: Schema.String,
}) {}

const cacheDir = `${homedir()}/Library/Caches/desktop-prayer-time`

const decode = Schema.decodeUnknownEffect(MonthResponse)

const toDays = (body: typeof MonthResponse.Type, utcOffset: string): ReadonlyArray<DaySchedule> =>
  body.data.jadwal.map((j) => ({
    date: j.date,
    source: "kemenag",
    times: {
      fajr: atLocal(j.date, j.subuh, utcOffset),
      sunrise: atLocal(j.date, j.terbit, utcOffset),
      dhuhr: atLocal(j.date, j.dzuhur, utcOffset),
      asr: atLocal(j.date, j.ashar, utcOffset),
      maghrib: atLocal(j.date, j.maghrib, utcOffset),
      isha: atLocal(j.date, j.isya, utcOffset),
    },
  }))

// One month of official times: disk cache first, then the network, which refills the cache.
export const kemenagMonth = Effect.fn("Kemenag.month")(function* (cityId: string, month: string, utcOffset: string) {
  const [year, mm] = month.split("-")
  const file = Bun.file(`${cacheDir}/${cityId}-${month}.json`)

  const cached = yield* Effect.tryPromise({
    try: async () => ((await file.exists()) ? await file.json() : undefined),
    catch: (e) => new KemenagError({ message: `cache read failed: ${String(e)}` }),
  })
  if (cached !== undefined) {
    const body = yield* decode(cached).pipe(Effect.mapError((e) => new KemenagError({ message: e.message })))
    return toDays(body, utcOffset)
  }

  const raw = yield* Effect.tryPromise({
    try: async () => {
      const res = await fetch(`https://api.myquran.com/v2/sholat/jadwal/${cityId}/${year}/${mm}`, {
        signal: AbortSignal.timeout(10_000),
      })
      if (!res.ok) throw new Error(`HTTP ${res.status}`)
      return (await res.json()) as unknown
    },
    catch: (e) => new KemenagError({ message: `fetch failed: ${String(e)}` }),
  })
  const body = yield* decode(raw).pipe(Effect.mapError((e) => new KemenagError({ message: e.message })))
  yield* Effect.tryPromise({
    try: async () => {
      await mkdir(cacheDir, { recursive: true })
      await Bun.write(file, JSON.stringify(raw))
    },
    catch: (e) => new KemenagError({ message: `cache write failed: ${String(e)}` }),
  }).pipe(Effect.catch((e) => Effect.logWarning(e.message)))
  return toDays(body, utcOffset)
})
