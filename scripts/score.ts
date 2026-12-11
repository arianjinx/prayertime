// The meter behind scripts/score. Each rung prints its number and its first failing case.
import { atLocal, computeDay, PRAYERS, type Prayer } from "../src/schedule.ts"

const MALANG = { latitude: -7.9666, longitude: 112.6326, utcOffset: "+07:00" }
const KEY: Record<Prayer, string> = { fajr: "subuh", sunrise: "terbit", dhuhr: "dzuhur", asr: "ashar", maghrib: "maghrib", isha: "isya" }
const root = `${import.meta.dir}/..`

// R1: offline calculation vs every Kemenag fixture, exact to the minute.
const r1 = async () => {
  let pass = 0
  let total = 0
  let first_fail = ""
  for (const name of new Bun.Glob("kota-malang-*.json").scanSync(`${root}/test/fixtures`)) {
    const days: Array<Record<string, string>> = (await Bun.file(`${root}/test/fixtures/${name}`).json()).data.jadwal
    for (const day of days) {
      const ours = computeDay(day.date!, MALANG)
      for (const p of PRAYERS) {
        total++
        const diff = (ours.times[p].getTime() - atLocal(day.date!, day[KEY[p]]!, "+07:00").getTime()) / 60_000
        if (diff === 0) pass++
        else if (!first_fail) first_fail = `${day.date} ${p}: ${diff > 0 ? "+" : ""}${diff} min`
      }
    }
  }
  return { pass, total, first_fail }
}

// R2: run the real shell headless for 6 s and check every tick independently:
// it lands within 50 ms after the wall-clock second, and the countdown equals ceil(target - now).
const r2 = async () => {
  const proc = Bun.spawn(["bun", "src/main.ts"], {
    cwd: root,
    env: { ...process.env, TRACE: "1", STATUS_ITEM_HOST: "cat" },
    stdout: "ignore",
    stderr: "pipe",
  })
  setTimeout(() => proc.kill(), 6_000)
  const lines = (await new Response(proc.stderr).text()).trim().split("\n").slice(1) // the first frame is the startup frame
  let pass = 0
  let first_fail = ""
  let worst_late_ms = 0
  for (const line of lines) {
    const [nowIso, , countdown, atIso] = line.split(" ")
    const now = Date.parse(nowIso!)
    const late = now % 1000
    worst_late_ms = Math.max(worst_late_ms, late)
    const total = Math.ceil((Date.parse(atIso!) - now) / 1000)
    const want = `-${Math.floor(total / 3600)}:${String(Math.floor((total % 3600) / 60)).padStart(2, "0")}:${String(total % 60).padStart(2, "0")}`
    if (late < 50 && countdown === want) pass++
    else if (!first_fail) first_fail = `${nowIso}: shows ${countdown}, want ${want}, ${late} ms late`
  }
  return { pass, total: lines.length, worst_late_ms, first_fail }
}

// R4: resident memory of the shell after startup, in MB (the Swift host is measured by hand for now).
const r4 = async () => {
  const proc = Bun.spawn(["bun", "src/main.ts"], { cwd: root, env: { ...process.env, STATUS_ITEM_HOST: "cat" }, stdout: "ignore" })
  await Bun.sleep(3_000)
  const rss = Number((await Bun.$`ps -o rss= -p ${proc.pid}`.text()).trim()) / 1024
  proc.kill()
  return { shell_rss_mb: Math.round(rss * 10) / 10 }
}

const r3 = async () => {
  const out = await Bun.$`bun audit --json`.cwd(root).nothrow().text()
  const found = Object.keys(JSON.parse(out || "{}")).length
  return { vulnerable_packages: found }
}

const commit = (await Bun.$`git rev-parse --short HEAD`.cwd(root).text()).trim()
const online = process.argv.includes("--online")
console.log(
  JSON.stringify({
    commit,
    R0: process.env.R0 ?? "unknown",
    R1: await r1(),
    R2: await r2(),
    ...(online ? { R3: await r3() } : {}),
    R4: await r4(),
  }),
)
