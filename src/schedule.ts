import { CalculationMethod, Coordinates, PrayerTimes, Rounding } from "adhan"

export const PRAYERS = ["fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha"] as const
export type Prayer = (typeof PRAYERS)[number]

export interface DaySchedule {
  readonly date: string
  readonly times: Readonly<Record<Prayer, Date>>
  readonly source: "kemenag" | "adhan"
}

export interface Place {
  readonly latitude: number
  readonly longitude: number
  readonly utcOffset: string
}

export const label = (prayer: Prayer, at: Date, utcOffset: string): string => {
  if (prayer === "dhuhr" && localDate(at, utcOffset).weekday === 5) return "Jumuah"
  return { fajr: "Fajr", sunrise: "Sunrise", dhuhr: "Dhuhr", asr: "Asr", maghrib: "Maghrib", isha: "Isha" }[prayer]
}

const offsetMs = (utcOffset: string): number => {
  const sign = utcOffset.startsWith("-") ? -1 : 1
  const [h, m] = utcOffset.slice(1).split(":").map(Number)
  return sign * ((h ?? 0) * 60 + (m ?? 0)) * 60_000
}

export const localDate = (at: Date, utcOffset: string) => {
  const shifted = new Date(at.getTime() + offsetMs(utcOffset))
  return { iso: shifted.toISOString().slice(0, 10), weekday: shifted.getUTCDay() }
}

export const addDays = (iso: string, days: number): string => {
  const d = new Date(`${iso}T00:00:00Z`)
  d.setUTCDate(d.getUTCDate() + days)
  return d.toISOString().slice(0, 10)
}

export const atLocal = (iso: string, hhmm: string, utcOffset: string): Date =>
  new Date(`${iso}T${hhmm}:00${utcOffset}`)

// Kemenag RI angles (Fajr 20°, Isha 18°) plus ihtiyat. Adjustments were fitted against Kemenag's
// published Kota Malang schedule for Dec and Jun 2026 (test/fixtures); see test/schedule.test.ts.
export const kemenagParams = () => {
  const params = CalculationMethod.Other()
  params.fajrAngle = 20
  params.ishaAngle = 18
  params.rounding = Rounding.Up
  params.methodAdjustments = { fajr: 2, sunrise: -4, dhuhr: 3, asr: 2, maghrib: 3, isha: 2 }
  return params
}

export const computeDay = (iso: string, place: Place): DaySchedule => {
  const [y, m, d] = iso.split("-").map(Number)
  const pt = new PrayerTimes(
    new Coordinates(place.latitude, place.longitude),
    new Date(y!, m! - 1, d!),
    kemenagParams(),
  )
  return {
    date: iso,
    source: "adhan",
    times: { fajr: pt.fajr, sunrise: pt.sunrise, dhuhr: pt.dhuhr, asr: pt.asr, maghrib: pt.maghrib, isha: pt.isha },
  }
}

export interface Upcoming {
  readonly prayer: Prayer
  readonly at: Date
}

export const nextPrayer = (days: ReadonlyArray<DaySchedule>, now: Date): Upcoming | undefined => {
  for (const day of days) {
    for (const prayer of PRAYERS) {
      const at = day.times[prayer]
      if (at.getTime() > now.getTime()) return { prayer, at }
    }
  }
  return undefined
}

// Remaining time, rounded up to the whole second so "0:00:00" lands exactly on the prayer time.
export const countdown = (now: Date, at: Date): string => {
  const total = Math.max(0, Math.ceil((at.getTime() - now.getTime()) / 1000))
  const h = Math.floor(total / 3600)
  const m = Math.floor((total % 3600) / 60)
  const s = total % 60
  return `-${h}:${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`
}

export const clock = (at: Date, utcOffset: string): string =>
  new Date(at.getTime() + offsetMs(utcOffset)).toISOString().slice(11, 16).replace(":", ".")

export const hijri = (now: Date, utcOffset: string): { day: string; month: string; year: string } => {
  const parts = new Intl.DateTimeFormat("en-u-ca-islamic-umalqura", {
    day: "2-digit",
    month: "long",
    year: "numeric",
    timeZone: "UTC",
  }).formatToParts(new Date(now.getTime() + offsetMs(utcOffset)))
  const get = (type: string) => parts.find((p) => p.type === type)?.value ?? ""
  return { day: get("day"), month: get("month"), year: get("year").replace(/\D/g, "") }
}
