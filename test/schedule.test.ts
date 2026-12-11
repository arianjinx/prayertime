import { describe, expect, test } from "bun:test"
import { atLocal, computeDay, countdown, label, nextPrayer, PRAYERS, type Prayer } from "../src/schedule.ts"

const MALANG = { latitude: -7.9666, longitude: 112.6326, utcOffset: "+07:00" }
const KEY: Record<Prayer, string> = { fajr: "subuh", sunrise: "terbit", dhuhr: "dzuhur", asr: "ashar", maghrib: "maghrib", isha: "isya" }

const fixture = async (month: string): Promise<Array<Record<string, string>>> =>
  (await Bun.file(`${import.meta.dir}/fixtures/kota-malang-${month}.json`).json()).data.jadwal

describe("offline calculation vs Kemenag Kota Malang", () => {
  for (const month of ["2026-12", "2026-06"]) {
    test(`${month}: every time within 1 minute, Fajr/Dhuhr/Asr/Isha exact on all but one day`, async () => {
      const days = await fixture(month)
      const misses: Record<Prayer, number> = { fajr: 0, sunrise: 0, dhuhr: 0, asr: 0, maghrib: 0, isha: 0 }
      for (const day of days) {
        const ours = computeDay(day.date!, MALANG)
        for (const p of PRAYERS) {
          const diff = (ours.times[p].getTime() - atLocal(day.date!, day[KEY[p]]!, "+07:00").getTime()) / 60_000
          expect(Math.abs(diff)).toBeLessThanOrEqual(1)
          if (diff !== 0) misses[p]++
        }
      }
      for (const p of ["fajr", "dhuhr", "asr", "isha"] as const) expect(misses[p]).toBeLessThanOrEqual(1)
    })
  }
})

describe("countdown", () => {
  const at = new Date("2026-12-11T11:26:00+07:00")
  test("hits zero exactly at the prayer time", () => {
    expect(countdown(at, at)).toBe("-0:00:00")
    expect(countdown(new Date(at.getTime() - 1), at)).toBe("-0:00:01")
    expect(countdown(new Date(at.getTime() - 1000), at)).toBe("-0:00:01")
    expect(countdown(new Date(at.getTime() - 1001), at)).toBe("-0:00:02")
  })
  test("formats hours", () => {
    expect(countdown(new Date("2026-12-11T08:22:57+07:00"), at)).toBe("-3:03:03")
  })
})

describe("nextPrayer", () => {
  const today = computeDay("2026-12-11", MALANG)
  const tomorrow = computeDay("2026-12-12", MALANG)
  test("after Isha it is tomorrow's Fajr", () => {
    const now = new Date(today.times.isha.getTime() + 1)
    expect(nextPrayer([today, tomorrow], now)).toEqual({ prayer: "fajr", at: tomorrow.times.fajr })
  })
  test("at the exact prayer instant it moves to the next one", () => {
    expect(nextPrayer([today, tomorrow], today.times.asr)?.prayer).toBe("maghrib")
  })
  test("Dhuhr is Jumuah on Friday only", () => {
    expect(label("dhuhr", today.times.dhuhr, "+07:00")).toBe("Jumuah")
    expect(label("dhuhr", tomorrow.times.dhuhr, "+07:00")).toBe("Dhuhr")
  })
})
