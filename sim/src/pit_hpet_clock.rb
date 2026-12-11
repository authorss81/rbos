module SimPitHpetClock
    constant PIT_BASE_HZ to 1193182
    constant PIT_MAX_DIVISOR to 65535
    constant DEFAULT_TICK_HZ to 100
    constant NS_PER_SECOND to 1000000000
    constant FS_PER_NS to 1000000
    constant FS_PER_SECOND to 1000000000000000
    constant HPET_BASE to 4272947200
    constant DEFAULT_HPET_PERIOD_FS to 10000000
    constant HPET_COUNTER_SPAN to 4294967296
    constant HPET_TIMER_COUNT to 8

    to clamp_positive(v1_value, v1_fallback)
        if v1_value <= 0 then
            give back v1_fallback
        end
        give back v1_value
    end

    to list_set(v2_items, v2_index, v2_value)
        set v2_out to []
        set v2_i to 0
        for each v2_item in v2_items
            if v2_i is v2_index then
                set v2_out to push(v2_out, v2_value)
            else
                set v2_out to push(v2_out, v2_item)
            end
            set v2_i to v2_i + 1
        end
        give back v2_out
    end

    to hpet_new_with(v3_period_fs, v3_span)
        set v3_period to clamp_positive(v3_period_fs, DEFAULT_HPET_PERIOD_FS)
        set v3_capacity to clamp_positive(v3_span, HPET_COUNTER_SPAN)
        give back {
            kind: "hpet",
            base: HPET_BASE,
            period_fs: v3_period,
            tick_capacity: v3_capacity,
            counter: 0,
            total_ticks: 0,
            elapsed_fs: 0,
            running: no,
            wraps: 0,
            reads: 0,
            writes: 0,
            advances: 0,
            alarms: [],
            alarm_hits: 0,
            last_alarm: -1,
            timers: HPET_TIMER_COUNT
        }
    end

    to hpet_new()
        give back hpet_new_with(DEFAULT_HPET_PERIOD_FS, HPET_COUNTER_SPAN)
    end

    to new_hpet()
        give back hpet_new()
    end

    to hpet_period_ns(v6_hpet)
        give back floor(v6_hpet.period_fs / FS_PER_NS)
    end

    to hpet_period_fs(v7_hpet)
        give back v7_hpet.period_fs
    end

    to hpet_base_hz(v8_hpet)
        give back floor(FS_PER_SECOND / v8_hpet.period_fs)
    end

    to hpet_sync(v9_hpet)
        set v9_ticks to floor(v9_hpet.elapsed_fs / v9_hpet.period_fs)
        set v9_hpet.total_ticks to v9_ticks
        set v9_hpet.counter to v9_ticks mod v9_hpet.tick_capacity
        set v9_hpet.wraps to floor(v9_ticks / v9_hpet.tick_capacity)
        give back v9_hpet
    end

    to hpet_start(v10_hpet)
        set v10_hpet.running to yes
        set v10_hpet.writes to v10_hpet.writes + 1
        give back v10_hpet
    end

    to hpet_stop(v11_hpet)
        set v11_hpet.running to no
        set v11_hpet.writes to v11_hpet.writes + 1
        give back v11_hpet
    end

    to hpet_fire_alarms(v21_hpet)
        set v21_now to floor(v21_hpet.elapsed_fs / FS_PER_NS)
        set v21_out to []
        set v21_hits to 0
        set v21_last to v21_hpet.last_alarm
        for each v21_alarm in v21_hpet.alarms
            set v21_fired to v21_alarm.fired
            if v21_fired is no then
                if v21_alarm.at <= v21_now then
                    set v21_fired to yes
                    set v21_hits to v21_hits + 1
                    set v21_last to v21_alarm.at
                end
            end
            set v21_out to push(v21_out, {at: v21_alarm.at, fired: v21_fired})
        end
        set v21_hpet.alarms to v21_out
        set v21_hpet.alarm_hits to v21_hpet.alarm_hits + v21_hits
        if v21_hits > 0 then
            set v21_hpet.last_alarm to v21_last
        end
        give back v21_hpet
    end

    to hpet_advance_fs(v12_hpet, v12_fs)
        if v12_fs < 0 then
            give back {
                ok: no,
                hpet: v12_hpet,
                fires: 0,
                ticks: v12_hpet.total_ticks,
                nanoseconds: floor(v12_hpet.elapsed_fs / FS_PER_NS),
                reason: "bad_fs"
            }
        end
        if v12_hpet.running is no then
            give back {
                ok: yes,
                hpet: v12_hpet,
                fires: 0,
                ticks: v12_hpet.total_ticks,
                nanoseconds: floor(v12_hpet.elapsed_fs / FS_PER_NS),
                reason: "stopped"
            }
        end
        set v12_hpet.elapsed_fs to v12_hpet.elapsed_fs + v12_fs
        set v12_hpet to hpet_sync(v12_hpet)
        set v12_hpet.advances to v12_hpet.advances + 1
        set v12_before to v12_hpet.alarm_hits
        set v12_hpet to hpet_fire_alarms(v12_hpet)
        set v12_fired to v12_hpet.alarm_hits - v12_before
        give back {
            ok: yes,
            hpet: v12_hpet,
            fires: v12_fired,
            ticks: v12_hpet.total_ticks,
            nanoseconds: floor(v12_hpet.elapsed_fs / FS_PER_NS),
            reason: "ok"
        }
    end

    to hpet_advance_ns(v13_hpet, v13_ns)
        if v13_ns < 0 then
            give back {
                ok: no,
                hpet: v13_hpet,
                fires: 0,
                ticks: v13_hpet.total_ticks,
                nanoseconds: floor(v13_hpet.elapsed_fs / FS_PER_NS),
                reason: "bad_ns"
            }
        end
        give back hpet_advance_fs(v13_hpet, v13_ns * FS_PER_NS)
    end

    to hpet_tick_once(v14_hpet)
        give back hpet_advance_fs(v14_hpet, v14_hpet.period_fs)
    end

    to hpet_now_ns(v15_hpet)
        give back floor(v15_hpet.elapsed_fs / FS_PER_NS)
    end

    to hpet_now_us(v16_hpet)
        give back floor(v16_hpet.elapsed_fs / (FS_PER_NS * 1000))
    end

    to hpet_now_ms(v17_hpet)
        give back floor(v17_hpet.elapsed_fs / (FS_PER_NS * 1000000))
    end

    to hpet_seconds(v18_hpet)
        give back floor(v18_hpet.elapsed_fs / FS_PER_SECOND)
    end

    to hpet_counter(v19_hpet)
        give back v19_hpet.counter
    end

    to hpet_read(v20_hpet)
        set v20_hpet.reads to v20_hpet.reads + 1
        give back {
            ok: yes,
            hpet: v20_hpet,
            counter: v20_hpet.counter,
            ticks: v20_hpet.total_ticks,
            nanoseconds: floor(v20_hpet.elapsed_fs / FS_PER_NS),
            wraps: v20_hpet.wraps,
            period_fs: v20_hpet.period_fs,
            reason: "ok"
        }
    end

    to hpet_set_alarm(v22_hpet, v22_at)
        set v22_now to floor(v22_hpet.elapsed_fs / FS_PER_NS)
        if v22_at < v22_now then
            give back {ok: no, hpet: v22_hpet, index: -1, reason: "in_past"}
        end
        set v22_hpet.alarms to push(v22_hpet.alarms, {at: v22_at, fired: no})
        set v22_hpet.writes to v22_hpet.writes + 1
        give back {
            ok: yes,
            hpet: v22_hpet,
            index: length(v22_hpet.alarms) - 1,
            reason: "ok"
        }
    end

    to hpet_pending_alarms(v23_hpet)
        set v23_count to 0
        for each v23_alarm in v23_hpet.alarms
            if v23_alarm.fired is no then
                set v23_count to v23_count + 1
            end
        end
        give back v23_count
    end

    to hpet_reset(v24_hpet)
        set v24_hpet.counter to 0
        set v24_hpet.total_ticks to 0
        set v24_hpet.elapsed_fs to 0
        set v24_hpet.wraps to 0
        set v24_hpet.alarms to []
        set v24_hpet.alarm_hits to 0
        set v24_hpet.last_alarm to -1
        set v24_hpet.reads to 0
        set v24_hpet.advances to 0
        set v24_hpet.writes to v24_hpet.writes + 1
        give back v24_hpet
    end

    to hpet_stats(v25_hpet)
        give back {
            kind: v25_hpet.kind,
            base: v25_hpet.base,
            period_fs: v25_hpet.period_fs,
            period_ns: floor(v25_hpet.period_fs / FS_PER_NS),
            tick_capacity: v25_hpet.tick_capacity,
            counter: v25_hpet.counter,
            total_ticks: v25_hpet.total_ticks,
            nanoseconds: floor(v25_hpet.elapsed_fs / FS_PER_NS),
            running: v25_hpet.running,
            wraps: v25_hpet.wraps,
            reads: v25_hpet.reads,
            advances: v25_hpet.advances,
            alarms: length(v25_hpet.alarms),
            pending_alarms: hpet_pending_alarms(v25_hpet),
            alarm_hits: v25_hpet.alarm_hits
        }
    end

    to pit_divisor_for(v26_hz)
        set v26_rate to clamp_positive(v26_hz, DEFAULT_TICK_HZ)
        set v26_divisor to floor((PIT_BASE_HZ + floor(v26_rate / 2)) / v26_rate)
        if v26_divisor < 1 then
            set v26_divisor to 1
        end
        if v26_divisor > PIT_MAX_DIVISOR then
            set v26_divisor to PIT_MAX_DIVISOR
        end
        give back v26_divisor
    end

    to pit_period_ns_for(v27_hz)
        set v27_rate to clamp_positive(v27_hz, DEFAULT_TICK_HZ)
        give back floor(NS_PER_SECOND / v27_rate)
    end

    to pit_new(v28_hz)
        set v28_rate to clamp_positive(v28_hz, DEFAULT_TICK_HZ)
        give back {
            kind: "pit",
            base_hz: PIT_BASE_HZ,
            hz: v28_rate,
            divisor: pit_divisor_for(v28_rate),
            period_ns: pit_period_ns_for(v28_rate),
            elapsed_ns: 0,
            ticks: 0,
            fires: 0,
            running: no,
            reads: 0,
            writes: 0,
            advances: 0,
            alarms: [],
            alarm_hits: 0,
            last_alarm: -1
        }
    end

    to new_pit(v29_hz)
        give back pit_new(v29_hz)
    end

    to pit_start(v30_pit)
        set v30_pit.running to yes
        set v30_pit.writes to v30_pit.writes + 1
        give back v30_pit
    end

    to pit_stop(v31_pit)
        set v31_pit.running to no
        set v31_pit.writes to v31_pit.writes + 1
        give back v31_pit
    end

    to pit_fire_alarms(v39_pit)
        set v39_now to v39_pit.elapsed_ns
        set v39_out to []
        set v39_hits to 0
        set v39_last to v39_pit.last_alarm
        for each v39_alarm in v39_pit.alarms
            set v39_fired to v39_alarm.fired
            if v39_fired is no then
                if v39_alarm.at <= v39_now then
                    set v39_fired to yes
                    set v39_hits to v39_hits + 1
                    set v39_last to v39_alarm.at
                end
            end
            set v39_out to push(v39_out, {at: v39_alarm.at, fired: v39_fired})
        end
        set v39_pit.alarms to v39_out
        set v39_pit.alarm_hits to v39_pit.alarm_hits + v39_hits
        if v39_hits > 0 then
            set v39_pit.last_alarm to v39_last
        end
        give back v39_pit
    end

    to pit_advance_ns(v32_pit, v32_ns)
        if v32_ns < 0 then
            give back {
                ok: no,
                pit: v32_pit,
                fires: 0,
                ticks: v32_pit.ticks,
                nanoseconds: v32_pit.elapsed_ns,
                reason: "bad_ns"
            }
        end
        if v32_pit.running is no then
            give back {
                ok: yes,
                pit: v32_pit,
                fires: 0,
                ticks: v32_pit.ticks,
                nanoseconds: v32_pit.elapsed_ns,
                reason: "stopped"
            }
        end
        set v32_pit.elapsed_ns to v32_pit.elapsed_ns + v32_ns
        set v32_due to floor(v32_pit.elapsed_ns / v32_pit.period_ns)
        set v32_fires to v32_due - v32_pit.ticks
        if v32_fires < 0 then
            set v32_fires to 0
        end
        set v32_pit.ticks to v32_due
        set v32_pit.fires to v32_pit.fires + v32_fires
        set v32_pit.advances to v32_pit.advances + 1
        set v32_pit to pit_fire_alarms(v32_pit)
        give back {
            ok: yes,
            pit: v32_pit,
            fires: v32_fires,
            ticks: v32_pit.ticks,
            nanoseconds: v32_pit.elapsed_ns,
            reason: "ok"
        }
    end

    to pit_tick(v33_pit)
        give back pit_advance_ns(v33_pit, v33_pit.period_ns)
    end

    to pit_now_ns(v34_pit)
        give back v34_pit.elapsed_ns
    end

    to pit_now_us(v35_pit)
        give back floor(v35_pit.elapsed_ns / 1000)
    end

    to pit_now_ms(v36_pit)
        give back floor(v36_pit.elapsed_ns / 1000000)
    end

    to pit_seconds(v37_pit)
        give back floor(v37_pit.elapsed_ns / NS_PER_SECOND)
    end

    to pit_ticks(v38_pit)
        give back v38_pit.ticks
    end

    to pit_set_alarm(v40_pit, v40_at)
        if v40_at < v40_pit.elapsed_ns then
            give back {ok: no, pit: v40_pit, index: -1, reason: "in_past"}
        end
        set v40_pit.alarms to push(v40_pit.alarms, {at: v40_at, fired: no})
        set v40_pit.writes to v40_pit.writes + 1
        give back {
            ok: yes,
            pit: v40_pit,
            index: length(v40_pit.alarms) - 1,
            reason: "ok"
        }
    end

    to pit_pending_alarms(v41_pit)
        set v41_count to 0
        for each v41_alarm in v41_pit.alarms
            if v41_alarm.fired is no then
                set v41_count to v41_count + 1
            end
        end
        give back v41_count
    end

    to pit_read(v42_pit)
        set v42_pit.reads to v42_pit.reads + 1
        give back {
            ok: yes,
            pit: v42_pit,
            ticks: v42_pit.ticks,
            nanoseconds: v42_pit.elapsed_ns,
            period_ns: v42_pit.period_ns,
            reason: "ok"
        }
    end

    to pit_reset(v43_pit)
        set v43_pit.elapsed_ns to 0
        set v43_pit.ticks to 0
        set v43_pit.fires to 0
        set v43_pit.alarms to []
        set v43_pit.alarm_hits to 0
        set v43_pit.last_alarm to -1
        set v43_pit.reads to 0
        set v43_pit.advances to 0
        set v43_pit.writes to v43_pit.writes + 1
        give back v43_pit
    end

    to pit_stats(v44_pit)
        give back {
            kind: v44_pit.kind,
            base_hz: v44_pit.base_hz,
            hz: v44_pit.hz,
            divisor: v44_pit.divisor,
            period_ns: v44_pit.period_ns,
            elapsed_ns: v44_pit.elapsed_ns,
            ticks: v44_pit.ticks,
            fires: v44_pit.fires,
            running: v44_pit.running,
            reads: v44_pit.reads,
            advances: v44_pit.advances,
            alarms: length(v44_pit.alarms),
            pending_alarms: pit_pending_alarms(v44_pit),
            alarm_hits: v44_pit.alarm_hits
        }
    end

    to clock_new()
        set v45_hpet to hpet_start(hpet_new())
        set v45_pit to pit_start(pit_new(DEFAULT_TICK_HZ))
        give back {
            kind: "clock",
            source: "hpet",
            hpet: v45_hpet,
            pit: v45_pit,
            selections: 0,
            advances: 0,
            reads: 0,
            alarms: [],
            alarm_hits: 0,
            last_alarm: -1
        }
    end

    to clock_new_with(v46_source)
        set v46_clock to clock_new()
        if v46_source is "pit" then
            set v46_clock.source to "pit"
            set v46_clock.selections to 1
        end
        give back v46_clock
    end

    to clock_set_source(v47_clock, v47_source)
        if v47_source is not "hpet" then
            if v47_source is not "pit" then
                give back {
                    ok: no,
                    clock: v47_clock,
                    source: v47_clock.source,
                    reason: "bad_source"
                }
            end
        end
        set v47_clock.source to v47_source
        set v47_clock.selections to v47_clock.selections + 1
        give back {
            ok: yes,
            clock: v47_clock,
            source: v47_clock.source,
            reason: "ok"
        }
    end

    to clock_best_source(v48_clock)
        if v48_clock.hpet.running is yes then
            give back "hpet"
        end
        if v48_clock.pit.running is yes then
            give back "pit"
        end
        give back "none"
    end

    to clock_fire_alarms(v70_clock)
        set v70_now to hpet_now_ns(v70_clock.hpet)
        set v70_out to []
        set v70_hits to 0
        set v70_last to v70_clock.last_alarm
        for each v70_alarm in v70_clock.alarms
            set v70_fired to v70_alarm.fired
            if v70_fired is no then
                if v70_alarm.at <= v70_now then
                    set v70_fired to yes
                    set v70_hits to v70_hits + 1
                    set v70_last to v70_alarm.at
                end
            end
            set v70_out to push(v70_out, {at: v70_alarm.at, fired: v70_fired})
        end
        set v70_clock.alarms to v70_out
        set v70_clock.alarm_hits to v70_clock.alarm_hits + v70_hits
        if v70_hits > 0 then
            set v70_clock.last_alarm to v70_last
        end
        give back v70_clock
    end

    to clock_advance_ns(v49_clock, v49_ns)
        if v49_ns < 0 then
            give back {
                ok: no,
                clock: v49_clock,
                fires: 0,
                ticks: 0,
                nanoseconds: hpet_now_ns(v49_clock.hpet),
                source: v49_clock.source,
                reason: "bad_ns"
            }
        end
        set v49_hpet_result to hpet_advance_ns(v49_clock.hpet, v49_ns)
        set v49_pit_result to pit_advance_ns(v49_clock.pit, v49_ns)
        set v49_clock.hpet to v49_hpet_result.hpet
        set v49_clock.pit to v49_pit_result.pit
        set v49_clock.advances to v49_clock.advances + 1
        set v49_ticks to v49_clock.hpet.total_ticks
        if v49_clock.source is "pit" then
            set v49_ticks to v49_clock.pit.ticks
        end
        set v49_before to v49_clock.alarm_hits
        set v49_clock to clock_fire_alarms(v49_clock)
        give back {
            ok: yes,
            clock: v49_clock,
            fires: v49_clock.alarm_hits - v49_before,
            ticks: v49_ticks,
            nanoseconds: hpet_now_ns(v49_clock.hpet),
            source: v49_clock.source,
            reason: "ok"
        }
    end

    to clock_tick(v50_clock)
        set v50_period to v50_clock.pit.period_ns
        give back clock_advance_ns(v50_clock, v50_period)
    end

    to clock_now_ns(v51_clock)
        give back hpet_now_ns(v51_clock.hpet)
    end

    to clock_now_us(v52_clock)
        give back hpet_now_us(v52_clock.hpet)
    end

    to clock_now_ms(v53_clock)
        give back hpet_now_ms(v53_clock.hpet)
    end

    to clock_seconds(v54_clock)
        give back hpet_seconds(v54_clock.hpet)
    end

    to clock_ticks(v55_clock)
        if v55_clock.source is "pit" then
            give back v55_clock.pit.ticks
        end
        give back v55_clock.hpet.total_ticks
    end

    to clock_set_alarm(v56_clock, v56_at)
        if v56_at < hpet_now_ns(v56_clock.hpet) then
            give back {ok: no, clock: v56_clock, index: -1, reason: "in_past"}
        end
        set v56_clock.alarms to push(v56_clock.alarms, {at: v56_at, fired: no})
        give back {
            ok: yes,
            clock: v56_clock,
            index: length(v56_clock.alarms) - 1,
            reason: "ok"
        }
    end

    to clock_pending_alarms(v57_clock)
        set v57_count to 0
        for each v57_alarm in v57_clock.alarms
            if v57_alarm.fired is no then
                set v57_count to v57_count + 1
            end
        end
        give back v57_count
    end

    to clock_read(v58_clock)
        set v58_clock.reads to v58_clock.reads + 1
        give back {
            ok: yes,
            clock: v58_clock,
            source: v58_clock.source,
            ticks: clock_ticks(v58_clock),
            nanoseconds: hpet_now_ns(v58_clock.hpet),
            reads: v58_clock.reads,
            reason: "ok"
        }
    end

    to clock_stats(v59_clock)
        give back {
            kind: v59_clock.kind,
            source: v59_clock.source,
            best_source: clock_best_source(v59_clock),
            selections: v59_clock.selections,
            advances: v59_clock.advances,
            reads: v59_clock.reads,
            ticks: clock_ticks(v59_clock),
            nanoseconds: hpet_now_ns(v59_clock.hpet),
            microseconds: hpet_now_us(v59_clock.hpet),
            milliseconds: hpet_now_ms(v59_clock.hpet),
            alarms: length(v59_clock.alarms),
            pending_alarms: clock_pending_alarms(v59_clock),
            alarm_hits: v59_clock.alarm_hits,
            hpet: hpet_stats(v59_clock.hpet),
            pit: pit_stats(v59_clock.pit)
        }
    end

    to tick_source_new(v60_hz)
        set v60_rate to clamp_positive(v60_hz, DEFAULT_TICK_HZ)
        give back {
            kind: "tick_source",
            hz: v60_rate,
            period_ns: pit_period_ns_for(v60_rate),
            elapsed_ns: 0,
            ticks: 0,
            fires: 0,
            running: no,
            reads: 0,
            advances: 0
        }
    end

    to new_tick_source(v61_hz)
        give back tick_source_new(v61_hz)
    end

    to tick_source_period_ns(v62_source)
        give back v62_source.period_ns
    end

    to tick_source_start(v68_source)
        set v68_source.running to yes
        give back v68_source
    end

    to tick_source_stop(v69_source)
        set v69_source.running to no
        give back v69_source
    end

    to tick_source_advance(v63_source, v63_ns)
        if v63_ns < 0 then
            give back {
                ok: no,
                source: v63_source,
                due: 0,
                ticks: v63_source.ticks,
                nanoseconds: v63_source.elapsed_ns,
                reason: "bad_ns"
            }
        end
        if v63_source.running is no then
            give back {
                ok: yes,
                source: v63_source,
                due: 0,
                ticks: v63_source.ticks,
                nanoseconds: v63_source.elapsed_ns,
                reason: "stopped"
            }
        end
        set v63_source.elapsed_ns to v63_source.elapsed_ns + v63_ns
        set v63_due_now to floor(v63_source.elapsed_ns / v63_source.period_ns)
        set v63_due to v63_due_now - v63_source.ticks
        if v63_due < 0 then
            set v63_due to 0
        end
        set v63_source.ticks to v63_due_now
        set v63_source.fires to v63_source.fires + v63_due
        set v63_source.advances to v63_source.advances + 1
        give back {
            ok: yes,
            source: v63_source,
            due: v63_due,
            ticks: v63_source.ticks,
            nanoseconds: v63_source.elapsed_ns,
            reason: "ok"
        }
    end

    to tick_source_tick(v64_source)
        give back tick_source_advance(v64_source, v64_source.period_ns)
    end

    to tick_source_now_ns(v65_source)
        give back v65_source.elapsed_ns
    end

    to tick_source_ticks(v66_source)
        give back v66_source.ticks
    end

    to tick_source_read(v67_source)
        set v67_source.reads to v67_source.reads + 1
        give back {
            ok: yes,
            source: v67_source,
            ticks: v67_source.ticks,
            nanoseconds: v67_source.elapsed_ns,
            reads: v67_source.reads,
            reason: "ok"
        }
    end

    to tick_source_stats(v71_source)
        give back {
            kind: v71_source.kind,
            hz: v71_source.hz,
            period_ns: v71_source.period_ns,
            elapsed_ns: v71_source.elapsed_ns,
            ticks: v71_source.ticks,
            fires: v71_source.fires,
            running: v71_source.running,
            reads: v71_source.reads,
            advances: v71_source.advances
        }
    end

    export all
end
