test "pit-hpet-clock: HPET defaults expose a high-resolution monotonic time base"
    import SimPitHpetClock
    set hpet to SimPitHpetClock.hpet_new()
    expect hpet.kind to be "hpet"
    expect hpet.base to be HPET_BASE
    expect hpet.period_fs to be DEFAULT_HPET_PERIOD_FS
    expect hpet.tick_capacity to be HPET_COUNTER_SPAN
    expect hpet.timers to be HPET_TIMER_COUNT
    expect hpet.total_ticks to be 0
    expect hpet.elapsed_fs to be 0
    expect hpet.running to be no
    expect SimPitHpetClock.hpet_period_ns(hpet) to be 10
    expect SimPitHpetClock.hpet_period_fs(hpet) to be DEFAULT_HPET_PERIOD_FS
    expect SimPitHpetClock.hpet_base_hz(hpet) to be 100000000

    set stopped to SimPitHpetClock.hpet_advance_ns(hpet, 5000000)
    expect stopped.ok to be yes
    expect stopped.reason to be "stopped"
    expect stopped.nanoseconds to be 0
    expect stopped.ticks to be 0

    set started to SimPitHpetClock.hpet_start(hpet)
    expect started.running to be yes
    set ticked to SimPitHpetClock.hpet_tick_once(started)
    expect ticked.ok to be yes
    expect ticked.ticks to be 1
    expect ticked.nanoseconds to be 10
    expect SimPitHpetClock.hpet_counter(ticked.hpet) to be 1
    expect SimPitHpetClock.hpet_stats(ticked.hpet).period_ns to be 10
end

test "pit-hpet-clock: HPET counter wraps while total ticks and nanoseconds stay monotonic"
    import SimPitHpetClock
    set hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new_with(DEFAULT_HPET_PERIOD_FS, 8))
    set first to SimPitHpetClock.hpet_advance_ns(hpet, 100)
    expect first.ok to be yes
    expect first.ticks to be 10
    expect first.nanoseconds to be 100
    expect first.hpet.counter to be 2
    expect first.hpet.wraps to be 1

    set read to SimPitHpetClock.hpet_read(first.hpet)
    expect read.ok to be yes
    expect read.counter to be 2
    expect read.ticks to be 10
    expect read.nanoseconds to be 100
    expect read.wraps to be 1
    expect read.period_fs to be DEFAULT_HPET_PERIOD_FS

    set second to SimPitHpetClock.hpet_advance_ns(read.hpet, 30)
    expect second.ticks to be 13
    expect second.nanoseconds to be 130
    expect second.hpet.counter to be 5
    expect second.hpet.wraps to be 1
    expect second.nanoseconds > read.nanoseconds to be yes
    expect second.ticks > read.ticks to be yes

    set third to SimPitHpetClock.hpet_advance_ns(second.hpet, 60)
    expect third.ticks to be 19
    expect third.hpet.counter to be 3
    expect third.hpet.wraps to be 2
    expect SimPitHpetClock.hpet_now_ns(third.hpet) to be 190
end

test "pit-hpet-clock: HPET accumulates sub-nanosecond periods and fires one-shot alarms"
    import SimPitHpetClock
    set hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new_with(2500000, HPET_COUNTER_SPAN))
    set one to SimPitHpetClock.hpet_advance_ns(hpet, 1)
    expect one.ticks to be 0
    expect one.nanoseconds to be 1
    set two to SimPitHpetClock.hpet_advance_ns(one.hpet, 1)
    expect two.ticks to be 0
    expect two.nanoseconds to be 2
    set three to SimPitHpetClock.hpet_advance_ns(two.hpet, 1)
    expect three.ticks to be 1
    expect three.nanoseconds to be 3
    expect SimPitHpetClock.hpet_period_ns(three.hpet) to be 2

    set armed to SimPitHpetClock.hpet_set_alarm(three.hpet, 10)
    expect armed.ok to be yes
    expect armed.index to be 0
    expect SimPitHpetClock.hpet_pending_alarms(armed.hpet) to be 1
    set past to SimPitHpetClock.hpet_set_alarm(armed.hpet, 2)
    expect past.ok to be no
    expect past.reason to be "in_past"

    set fired to SimPitHpetClock.hpet_advance_ns(armed.hpet, 7)
    expect fired.nanoseconds to be 10
    expect fired.fires to be 1
    expect fired.hpet.last_alarm to be 10
    expect fired.hpet.alarm_hits to be 1
    expect SimPitHpetClock.hpet_pending_alarms(fired.hpet) to be 0
    set idle to SimPitHpetClock.hpet_advance_ns(fired.hpet, 1)
    expect idle.fires to be 0
    expect idle.hpet.alarm_hits to be 1

    set longer to SimPitHpetClock.hpet_advance_ns(idle.hpet, 2000)
    expect SimPitHpetClock.hpet_now_us(longer.hpet) to be 2
    expect SimPitHpetClock.hpet_now_ms(longer.hpet) to be 0
    expect SimPitHpetClock.hpet_seconds(longer.hpet) to be 0
    set reset to SimPitHpetClock.hpet_reset(longer.hpet)
    expect reset.total_ticks to be 0
    expect reset.elapsed_fs to be 0
    expect reset.alarm_hits to be 0
end

test "pit-hpet-clock: PIT divisor, tick accumulation and alarms stay deterministic"
    import SimPitHpetClock
    set pit to SimPitHpetClock.pit_new(100)
    expect pit.kind to be "pit"
    expect pit.base_hz to be PIT_BASE_HZ
    expect pit.hz to be 100
    expect pit.divisor to be 11932
    expect pit.period_ns to be 10000000
    expect pit.running to be no
    expect SimPitHpetClock.pit_divisor_for(1000) to be 1193
    expect SimPitHpetClock.pit_period_ns_for(1000) to be 1000000

    set stopped to SimPitHpetClock.pit_advance_ns(pit, 50000000)
    expect stopped.reason to be "stopped"
    expect stopped.ticks to be 0

    set pit to SimPitHpetClock.pit_start(pit)
    set first to SimPitHpetClock.pit_advance_ns(pit, 25000000)
    expect first.ok to be yes
    expect first.fires to be 2
    expect first.ticks to be 2
    expect first.nanoseconds to be 25000000
    set second to SimPitHpetClock.pit_advance_ns(first.pit, 5000000)
    expect second.fires to be 1
    expect second.ticks to be 3
    set same to SimPitHpetClock.pit_advance_ns(second.pit, 4999999)
    expect same.fires to be 0
    expect same.ticks to be 3
    expect same.nanoseconds to be 34999999
    expect SimPitHpetClock.pit_now_us(same.pit) to be 34999
    expect SimPitHpetClock.pit_now_ms(same.pit) to be 34
    expect SimPitHpetClock.pit_seconds(same.pit) to be 0
    expect SimPitHpetClock.pit_ticks(same.pit) to be 3
    expect SimPitHpetClock.pit_advance_ns(same.pit, -1).reason to be "bad_ns"

    set armed to SimPitHpetClock.pit_set_alarm(same.pit, 40000000)
    expect armed.ok to be yes
    set fired to SimPitHpetClock.pit_advance_ns(armed.pit, 5000001)
    expect fired.ticks to be 4
    expect fired.fires to be 1
    expect fired.pit.alarm_hits to be 1
    expect fired.pit.last_alarm to be 40000000
    expect SimPitHpetClock.pit_pending_alarms(fired.pit) to be 0
    expect SimPitHpetClock.pit_set_alarm(fired.pit, 1).ok to be no

    set read to SimPitHpetClock.pit_read(fired.pit)
    expect read.ticks to be 4
    expect read.period_ns to be 10000000
    set stopped_pit to SimPitHpetClock.pit_stop(read.pit)
    expect SimPitHpetClock.pit_advance_ns(stopped_pit, 10000000).fires to be 0
    set reset to SimPitHpetClock.pit_reset(stopped_pit)
    expect reset.ticks to be 0
    expect SimPitHpetClock.pit_stats(SimPitHpetClock.pit_new(1000)).hz to be 1000
end

test "pit-hpet-clock: clock selects a source, advances both time bases and fires alarms"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new()
    expect clock.kind to be "clock"
    expect clock.source to be "hpet"
    expect clock.hpet.running to be yes
    expect clock.pit.running to be yes
    expect SimPitHpetClock.clock_best_source(clock) to be "hpet"
    expect SimPitHpetClock.clock_now_ns(clock) to be 0
    expect SimPitHpetClock.clock_ticks(clock) to be 0

    set tiny to SimPitHpetClock.clock_advance_ns(clock, 7)
    expect tiny.ok to be yes
    expect tiny.nanoseconds to be 7
    expect SimPitHpetClock.clock_now_ns(tiny.clock) to be 7
    expect tiny.clock.pit.elapsed_ns to be 7

    set selected to SimPitHpetClock.clock_set_source(tiny.clock, "pit")
    expect selected.ok to be yes
    expect selected.source to be "pit"
    expect selected.clock.selections to be 1
    set bad to SimPitHpetClock.clock_set_source(selected.clock, "tsc")
    expect bad.ok to be no
    expect bad.reason to be "bad_source"
    set clock to bad.clock

    set armed to SimPitHpetClock.clock_set_alarm(clock, 20000000)
    expect armed.ok to be yes
    expect SimPitHpetClock.clock_pending_alarms(armed.clock) to be 1
    set step to SimPitHpetClock.clock_advance_ns(armed.clock, 9999993)
    expect step.nanoseconds to be 10000000
    expect step.fires to be 0
    expect step.source to be "pit"
    expect step.ticks to be 1
    expect SimPitHpetClock.clock_ticks(step.clock) to be 1

    set hit to SimPitHpetClock.clock_advance_ns(step.clock, 10000000)
    expect hit.nanoseconds to be 20000000
    expect hit.fires to be 1
    expect hit.clock.alarm_hits to be 1
    expect hit.clock.last_alarm to be 20000000
    expect SimPitHpetClock.clock_pending_alarms(hit.clock) to be 0
    expect SimPitHpetClock.clock_now_us(hit.clock) to be 20000
    expect SimPitHpetClock.clock_now_ms(hit.clock) to be 20
    expect SimPitHpetClock.clock_seconds(hit.clock) to be 0
    expect SimPitHpetClock.clock_advance_ns(hit.clock, -5).reason to be "bad_ns"

    set read to SimPitHpetClock.clock_read(hit.clock)
    expect read.reads to be 1
    expect read.nanoseconds to be 20000000
    expect read.ticks to be 2
    set stats to SimPitHpetClock.clock_stats(read.clock)
    expect stats.best_source to be "hpet"
    expect stats.source to be "pit"
    expect stats.nanoseconds to be 20000000
    expect stats.hpet.total_ticks to be 2000000
    expect stats.pit.ticks to be 2

    set paused to SimPitHpetClock.hpet_stop(read.clock.hpet)
    set no_hpet to read.clock
    set no_hpet.hpet to paused
    expect SimPitHpetClock.clock_best_source(no_hpet) to be "pit"
    set via_pit to SimPitHpetClock.clock_new_with("pit")
    expect via_pit.source to be "pit"
    expect via_pit.selections to be 1
end

test "pit-hpet-clock: tick source emits integer tick counts without losing fractional time"
    import SimPitHpetClock
    set source to SimPitHpetClock.tick_source_new(100)
    expect source.kind to be "tick_source"
    expect source.hz to be 100
    expect source.period_ns to be 10000000
    expect source.running to be no
    expect SimPitHpetClock.tick_source_period_ns(source) to be 10000000

    set paused to SimPitHpetClock.tick_source_advance(source, 50000000)
    expect paused.reason to be "stopped"
    expect paused.due to be 0

    set source to SimPitHpetClock.tick_source_start(source)
    set first to SimPitHpetClock.tick_source_advance(source, 25000000)
    expect first.ok to be yes
    expect first.due to be 2
    expect first.ticks to be 2
    expect first.nanoseconds to be 25000000
    set second to SimPitHpetClock.tick_source_advance(first.source, 5000000)
    expect second.due to be 1
    expect second.ticks to be 3
    set same to SimPitHpetClock.tick_source_advance(second.source, 4999999)
    expect same.due to be 0
    expect same.ticks to be 3
    expect same.nanoseconds to be 34999999
    set ticked to SimPitHpetClock.tick_source_tick(same.source)
    expect ticked.due to be 1
    expect ticked.ticks to be 4
    expect ticked.nanoseconds to be 44999999
    expect SimPitHpetClock.tick_source_now_ns(ticked.source) to be 44999999
    expect SimPitHpetClock.tick_source_ticks(ticked.source) to be 4
    expect SimPitHpetClock.tick_source_advance(ticked.source, -1).reason to be "bad_ns"

    set read to SimPitHpetClock.tick_source_read(ticked.source)
    expect read.reads to be 1
    expect read.ticks to be 4
    set stopped to SimPitHpetClock.tick_source_stop(read.source)
    expect SimPitHpetClock.tick_source_advance(stopped, 10000000).due to be 0
    set stats to SimPitHpetClock.tick_source_stats(stopped)
    expect stats.hz to be 100
    expect stats.period_ns to be 10000000
    expect stats.ticks to be 4
    expect stats.fires to be 4
    expect stats.running to be no
    set fast to SimPitHpetClock.tick_source_new(1000)
    expect fast.period_ns to be 1000000
end

test "pit-hpet-clock: extreme rates stay well-defined and reset helpers restore counters"
    import SimPitHpetClock
    set fast to SimPitHpetClock.pit_new(NS_PER_SECOND * 4)
    expect fast.period_ns to be 1
    set fast to SimPitHpetClock.pit_start(fast)
    set advanced to SimPitHpetClock.pit_advance_ns(fast, 10)
    expect advanced.ok to be yes
    expect advanced.ticks to be 10
    expect advanced.nanoseconds to be 10
    expect SimPitHpetClock.pit_now_s(advanced.pit) to be 0

    set ticker to SimPitHpetClock.tick_source_new(NS_PER_SECOND * 4)
    expect ticker.period_ns to be 1
    set ticker to SimPitHpetClock.tick_source_start(ticker)
    set ticked to SimPitHpetClock.tick_source_advance(ticker, 3)
    expect ticked.ok to be yes
    expect ticked.due to be 3
    expect SimPitHpetClock.tick_source_now_us(ticked.source) to be 0
    expect SimPitHpetClock.tick_source_now_ms(ticked.source) to be 0
    expect SimPitHpetClock.tick_source_now_s(ticked.source) to be 0
    set reset to SimPitHpetClock.tick_source_reset(ticked.source)
    expect reset.ticks to be 0
    expect reset.elapsed_ns to be 0
    expect reset.running to be yes
end

test "pit-hpet-clock: clock follows the selected source when the other source is stopped"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new_with("pit")
    expect clock.source to be "pit"
    set clock.hpet to SimPitHpetClock.hpet_stop(clock.hpet)
    set first to SimPitHpetClock.clock_advance_ns(clock, 25000000)
    expect first.ok to be yes
    expect first.nanoseconds to be 25000000
    expect first.ticks to be 2
    expect SimPitHpetClock.clock_now_ns(first.clock) to be 25000000
    expect first.clock.hpet.elapsed_fs to be 0
    expect first.clock.hpet.running to be no
    expect first.clock.pit.running to be yes

    set armed to SimPitHpetClock.clock_set_alarm(first.clock, 30000000)
    expect armed.ok to be yes
    expect SimPitHpetClock.clock_pending_alarms(armed.clock) to be 1
    set hit to SimPitHpetClock.clock_advance_ns(armed.clock, 5000000)
    expect hit.fires to be 1
    expect hit.nanoseconds to be 30000000
    expect hit.clock.last_alarm to be 30000000
    expect hit.clock.alarm_hits to be 1
    expect SimPitHpetClock.clock_now_ms(hit.clock) to be 30
    expect SimPitHpetClock.clock_now_s(hit.clock) to be 0

    set reset to SimPitHpetClock.clock_reset(hit.clock)
    expect reset.alarm_hits to be 0
    expect SimPitHpetClock.clock_now_ns(reset) to be 0
    expect SimPitHpetClock.clock_pending_alarms(reset) to be 0
    expect reset.pit.ticks to be 0
    expect reset.hpet.total_ticks to be 0
end

test "pit-hpet-clock: multiple HPET alarms fire exactly once and keep the latest deadline"
    import SimPitHpetClock
    set hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new())
    set first to SimPitHpetClock.hpet_set_alarm(hpet, 100)
    expect first.ok to be yes
    set second to SimPitHpetClock.hpet_set_alarm(first.hpet, 50)
    expect second.ok to be yes
    set fired to SimPitHpetClock.hpet_advance_ns(second.hpet, 200)
    expect fired.fires to be 2
    expect fired.hpet.alarm_hits to be 2
    expect fired.hpet.last_alarm to be 100
    expect SimPitHpetClock.hpet_pending_alarms(fired.hpet) to be 0
    expect SimPitHpetClock.hpet_now_s(fired.hpet) to be 0
    set idle to SimPitHpetClock.hpet_advance_ns(fired.hpet, 1)
    expect idle.fires to be 0
    expect idle.hpet.alarm_hits to be 2
end

test "pit-hpet-clock: alarm queues are capped and fired entries are pruned"
    import SimPitHpetClock
    set hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new())
    set i to 0
    while i < MAX_ALARMS
        set armed to SimPitHpetClock.hpet_set_alarm(hpet, 1000000 + i)
        expect armed.ok to be yes
        set hpet to armed.hpet
        set i to i + 1
    end
    expect SimPitHpetClock.hpet_pending_alarms(hpet) to be MAX_ALARMS
    set full to SimPitHpetClock.hpet_set_alarm(hpet, 2000000)
    expect full.ok to be no
    expect full.reason to be "full"
    expect length(full.hpet.alarms) to be MAX_ALARMS
    set fired to SimPitHpetClock.hpet_advance_ns(hpet, 1000000 + MAX_ALARMS)
    expect fired.fires to be MAX_ALARMS
    expect fired.hpet.alarm_hits to be MAX_ALARMS
    expect fired.hpet.alarms to be []
    expect SimPitHpetClock.hpet_pending_alarms(fired.hpet) to be 0
    set rearmed to SimPitHpetClock.hpet_set_alarm(fired.hpet, SimPitHpetClock.hpet_now_ns(fired.hpet))
    expect rearmed.ok to be yes
    expect SimPitHpetClock.hpet_pending_alarms(rearmed.hpet) to be 1

    set pit to SimPitHpetClock.pit_start(SimPitHpetClock.pit_new(100))
    set p to 0
    while p < MAX_ALARMS
        set parm to SimPitHpetClock.pit_set_alarm(pit, 100000000 + p)
        set pit to parm.pit
        set p to p + 1
    end
    expect SimPitHpetClock.pit_set_alarm(pit, 200000000).reason to be "full"
    set pit_fired to SimPitHpetClock.pit_advance_ns(pit, 100000000 + MAX_ALARMS)
    expect pit_fired.pit.alarm_hits to be MAX_ALARMS
    expect pit_fired.pit.alarms to be []

    set clock to SimPitHpetClock.clock_new()
    set c to 0
    while c < MAX_ALARMS
        set carm to SimPitHpetClock.clock_set_alarm(clock, 1000000 + c)
        set clock to carm.clock
        set c to c + 1
    end
    expect SimPitHpetClock.clock_set_alarm(clock, 2000000).reason to be "full"
    set cfired to SimPitHpetClock.clock_advance_ns(clock, 1000000 + MAX_ALARMS)
    expect cfired.fires to be MAX_ALARMS
    expect cfired.clock.alarms to be []
end

test "pit-hpet-clock: clock_tick advances by the selected source period"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new()
    set first to SimPitHpetClock.clock_tick(clock)
    expect first.ok to be yes
    expect first.nanoseconds to be 10
    expect first.ticks to be 1
    expect SimPitHpetClock.clock_ticks(first.clock) to be 1
    expect first.clock.pit.ticks to be 0
    expect SimPitHpetClock.clock_stats(first.clock).hpet.period_ns to be 10

    set selected to SimPitHpetClock.clock_set_source(first.clock, "pit")
    expect selected.ok to be yes
    set pit_tick to SimPitHpetClock.clock_tick(selected.clock)
    expect pit_tick.source to be "pit"
    expect pit_tick.nanoseconds to be 10000010
    expect pit_tick.ticks to be 1
    expect SimPitHpetClock.clock_ticks(pit_tick.clock) to be 1
    expect SimPitHpetClock.clock_now_ns(pit_tick.clock) > first.nanoseconds to be yes

    set custom to SimPitHpetClock.clock_new()
    set custom.hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new_with(2500000, HPET_COUNTER_SPAN))
    set sub to SimPitHpetClock.clock_tick(custom)
    expect sub.nanoseconds to be 2
    expect sub.ticks to be 0
    expect SimPitHpetClock.clock_ticks(sub.clock) to be 0
end

test "pit-hpet-clock: switching source rebases a lagging clock to keep time monotonic"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new()
    set hpet_advance to SimPitHpetClock.hpet_advance_ns(clock.hpet, 25000000)
    set clock.hpet to hpet_advance.hpet
    set before to SimPitHpetClock.clock_now_ns(clock)
    expect before to be 25000000
    expect clock.pit.elapsed_ns to be 0

    set switched to SimPitHpetClock.clock_set_source(clock, "pit")
    expect switched.ok to be yes
    expect switched.source to be "pit"
    expect switched.rebased_ns to be 25000000
    expect switched.clock.pit.elapsed_ns to be 25000000
    expect SimPitHpetClock.clock_now_ns(switched.clock) to be before
    expect switched.clock.hpet.elapsed_fs to be 25000000000000
    expect switched.clock.pit.ticks to be 2

    set forward to SimPitHpetClock.clock_advance_ns(switched.clock, 10000000)
    expect forward.nanoseconds to be 35000000
    set switched_back to SimPitHpetClock.clock_set_source(forward.clock, "hpet")
    expect switched_back.ok to be yes
    expect switched_back.rebased_ns to be 0
    expect SimPitHpetClock.clock_now_ns(switched_back.clock) to be 35000000
end

test "pit-hpet-clock: malformed numeric inputs are rejected without poisoning state"
    import SimPitHpetClock
    set bad_hpet to SimPitHpetClock.hpet_new_with(nothing, "wide")
    expect bad_hpet.period_fs to be DEFAULT_HPET_PERIOD_FS
    expect bad_hpet.tick_capacity to be HPET_COUNTER_SPAN
    expect SimPitHpetClock.hpet_new_with(1.5, 8).period_fs to be DEFAULT_HPET_PERIOD_FS

    set hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new())
    expect SimPitHpetClock.hpet_advance_ns(hpet, nothing).reason to be "bad_ns"
    expect SimPitHpetClock.hpet_advance_ns(hpet, "5").reason to be "bad_ns"
    expect SimPitHpetClock.hpet_advance_ns(hpet, 1.5).reason to be "bad_ns"
    expect SimPitHpetClock.hpet_advance_fs(hpet, nothing).reason to be "bad_fs"
    expect SimPitHpetClock.hpet_advance_fs(hpet, 1.5).reason to be "bad_fs"
    expect SimPitHpetClock.hpet_set_alarm(hpet, nothing).reason to be "bad_at"
    expect SimPitHpetClock.hpet_set_alarm(hpet, "soon").reason to be "bad_at"
    expect SimPitHpetClock.hpet_set_alarm(hpet, 1.5).reason to be "bad_at"
    expect SimPitHpetClock.hpet_pending_alarms(hpet) to be 0

    set pit to SimPitHpetClock.pit_start(SimPitHpetClock.pit_new(100))
    expect SimPitHpetClock.pit_advance_ns(pit, nothing).reason to be "bad_ns"
    expect SimPitHpetClock.pit_advance_ns(pit, "5").reason to be "bad_ns"
    expect SimPitHpetClock.pit_set_alarm(pit, nothing).reason to be "bad_at"
    expect SimPitHpetClock.pit_new(nothing).hz to be DEFAULT_TICK_HZ

    set source to SimPitHpetClock.tick_source_start(SimPitHpetClock.tick_source_new(100))
    expect SimPitHpetClock.tick_source_advance(source, nothing).reason to be "bad_ns"
    expect SimPitHpetClock.tick_source_advance(source, "5").reason to be "bad_ns"

    set clock to SimPitHpetClock.clock_new()
    set advanced to SimPitHpetClock.clock_advance_ns(clock, 20)
    expect SimPitHpetClock.clock_ticks(advanced.clock) to be 2
    set bad_clock to SimPitHpetClock.clock_advance_ns(advanced.clock, nothing)
    expect bad_clock.ok to be no
    expect bad_clock.reason to be "bad_ns"
    expect bad_clock.ticks to be 2
    expect SimPitHpetClock.clock_advance_ns(advanced.clock, -1).ticks to be 2
    expect SimPitHpetClock.clock_advance_ns(advanced.clock, "5").reason to be "bad_ns"
    expect SimPitHpetClock.clock_set_alarm(advanced.clock, nothing).reason to be "bad_at"
    expect SimPitHpetClock.clock_set_source(advanced.clock, nothing).reason to be "bad_source"
    expect SimPitHpetClock.clock_set_source(advanced.clock, 5).reason to be "bad_source"
end

test "pit-hpet-clock: zeroed fields are repaired before any division"
    import SimPitHpetClock
    set hpet to SimPitHpetClock.hpet_new()
    set hpet.period_fs to 0
    set hpet.tick_capacity to 0
    expect SimPitHpetClock.hpet_base_hz(hpet) to be 100000000
    expect SimPitHpetClock.hpet_period_ns(hpet) to be 10
    expect SimPitHpetClock.hpet_stats(hpet).tick_capacity to be HPET_COUNTER_SPAN
    set hpet to SimPitHpetClock.hpet_start(hpet)
    set advanced to SimPitHpetClock.hpet_advance_ns(hpet, 10)
    expect advanced.ok to be yes
    expect advanced.hpet.period_fs to be DEFAULT_HPET_PERIOD_FS
    expect advanced.hpet.tick_capacity to be HPET_COUNTER_SPAN
    expect advanced.ticks to be 1

    set pit to SimPitHpetClock.pit_new(100)
    set pit.period_ns to 0
    set pit to SimPitHpetClock.pit_start(pit)
    set pit_advanced to SimPitHpetClock.pit_advance_ns(pit, 10000000)
    expect pit_advanced.ok to be yes
    expect pit_advanced.pit.period_ns to be 10000000
    expect pit_advanced.ticks to be 1
    expect SimPitHpetClock.pit_tick(pit_advanced.pit).ticks to be 2

    set source to SimPitHpetClock.tick_source_new(100)
    set source.period_ns to 0
    set source to SimPitHpetClock.tick_source_start(source)
    set ticked to SimPitHpetClock.tick_source_advance(source, 10000000)
    expect ticked.ok to be yes
    expect ticked.source.period_ns to be 10000000
    expect ticked.due to be 1
    expect SimPitHpetClock.tick_source_stats(ticked.source).period_ns to be 10000000
end

test "pit-hpet-clock: stopping the active source never rewinds time and keeps advancing"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new()
    set external to SimPitHpetClock.hpet_advance_ns(clock.hpet, 25000000)
    set clock.hpet to external.hpet
    expect SimPitHpetClock.clock_now_ns(clock) to be 25000000
    set clock.hpet to SimPitHpetClock.hpet_stop(clock.hpet)
    expect SimPitHpetClock.clock_now_ns(clock) to be 25000000
    expect SimPitHpetClock.clock_ticks(clock) to be 0

    set advanced to SimPitHpetClock.clock_advance_ns(clock, 5000000)
    expect advanced.ok to be yes
    expect advanced.nanoseconds to be 30000000
    expect advanced.nanoseconds > 25000000 to be yes
    expect advanced.clock.pit.elapsed_ns to be 30000000
    expect SimPitHpetClock.clock_now_ns(advanced.clock) to be 30000000
    expect SimPitHpetClock.clock_ticks(advanced.clock) to be 3
    set stats to SimPitHpetClock.clock_stats(advanced.clock)
    expect stats.nanoseconds to be 30000000
    expect stats.ticks to be 3
    expect stats.pit.ticks to be 3

    set resumed_hpet to SimPitHpetClock.hpet_start(advanced.clock.hpet)
    set resumed_clock to advanced.clock
    set resumed_clock.hpet to resumed_hpet
    set switched to SimPitHpetClock.clock_set_source(resumed_clock, "hpet")
    expect switched.ok to be yes
    expect SimPitHpetClock.clock_now_ns(switched.clock) to be 30000000
    expect SimPitHpetClock.clock_now_ns(switched.clock) < 30000000 to be no
    expect switched.clock.hpet.elapsed_fs to be 30000000000000
end

test "pit-hpet-clock: oversized advances are rejected without mutating state"
    import SimPitHpetClock
    set hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new())
    set hu to SimPitHpetClock.hpet_advance_ns(hpet, MAX_ADVANCE_NS * 2)
    expect hu.ok to be no
    expect hu.reason to be "too_large"
    expect hu.hpet.elapsed_fs to be 0
    set hf to SimPitHpetClock.hpet_advance_fs(hpet, MAX_ADVANCE_FS * 2)
    expect hf.ok to be no
    expect hf.reason to be "too_large"
    expect hf.hpet.elapsed_fs to be 0

    set pit to SimPitHpetClock.pit_start(SimPitHpetClock.pit_new(100))
    set pu to SimPitHpetClock.pit_advance_ns(pit, MAX_ADVANCE_NS * 2)
    expect pu.ok to be no
    expect pu.reason to be "too_large"
    expect pu.pit.elapsed_ns to be 0
    set full_pit to SimPitHpetClock.pit_start(SimPitHpetClock.pit_new(100))
    set full_pit.elapsed_ns to MAX_ELAPSED_NS
    expect SimPitHpetClock.pit_advance_ns(full_pit, 1).reason to be "too_large"

    set source to SimPitHpetClock.tick_source_start(SimPitHpetClock.tick_source_new(100))
    set tu to SimPitHpetClock.tick_source_advance(source, MAX_ADVANCE_NS * 2)
    expect tu.ok to be no
    expect tu.reason to be "too_large"
    expect tu.source.elapsed_ns to be 0

    set clock to SimPitHpetClock.clock_new()
    set cu to SimPitHpetClock.clock_advance_ns(clock, MAX_ADVANCE_NS * 2)
    expect cu.ok to be no
    expect cu.reason to be "too_large"
    expect SimPitHpetClock.clock_now_ns(cu.clock) to be 0
    set capped to SimPitHpetClock.clock_new()
    set capped.last_now_ns to MAX_ELAPSED_NS
    expect SimPitHpetClock.clock_advance_ns(capped, 1).reason to be "too_large"
end

test "pit-hpet-clock: sub-nanosecond HPET periods clamp and source constructors validate"
    import SimPitHpetClock
    set hpet to SimPitHpetClock.hpet_new_with(500000, HPET_COUNTER_SPAN)
    expect SimPitHpetClock.hpet_period_ns(hpet) to be 1
    expect SimPitHpetClock.hpet_stats(hpet).period_ns to be 1
    set bad to SimPitHpetClock.clock_new_with("tsc")
    expect bad.source to be "hpet"
    expect bad.selections to be 0
    set empty to SimPitHpetClock.clock_new_with("")
    expect empty.source to be "hpet"
    expect empty.selections to be 0
    set resetable to SimPitHpetClock.clock_new_with("pit")
    expect resetable.source to be "pit"
    expect resetable.selections to be 1
    set reset to SimPitHpetClock.clock_reset(resetable)
    expect reset.selections to be 0
    expect SimPitHpetClock.clock_now_ns(reset) to be 0
end

test "pit-hpet-clock: clock_tick carries sub-nanosecond HPET remainders across ticks"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new()
    set clock.hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new_with(2500000, HPET_COUNTER_SPAN))
    set one to SimPitHpetClock.clock_tick(clock)
    expect one.ok to be yes
    expect one.nanoseconds to be 2
    expect one.clock.tick_remainder_fs to be 500000
    set two to SimPitHpetClock.clock_tick(one.clock)
    expect two.nanoseconds to be 5
    expect two.clock.tick_remainder_fs to be 0
    set three to SimPitHpetClock.clock_tick(two.clock)
    expect three.nanoseconds to be 7
    set four to SimPitHpetClock.clock_tick(three.clock)
    expect four.nanoseconds to be 10
    expect SimPitHpetClock.clock_now_ns(four.clock) to be 10
    expect four.clock.hpet.elapsed_fs to be 10000000
    expect SimPitHpetClock.clock_stats(four.clock).hpet.total_ticks to be 4
    expect SimPitHpetClock.clock_tick(four.clock).nanoseconds to be 12

    set sub to SimPitHpetClock.clock_new()
    set sub.hpet to SimPitHpetClock.hpet_start(SimPitHpetClock.hpet_new_with(500000, HPET_COUNTER_SPAN))
    set zero to SimPitHpetClock.clock_tick(sub)
    expect zero.ok to be yes
    expect zero.nanoseconds to be 0
    expect zero.clock.tick_remainder_fs to be 500000
    set half to SimPitHpetClock.clock_tick(zero.clock)
    expect half.nanoseconds to be 1
    expect half.clock.tick_remainder_fs to be 0
end

test "pit-hpet-clock: advancing with every source stopped is rejected without fake progress"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new()
    set clock.hpet to SimPitHpetClock.hpet_stop(clock.hpet)
    set clock.pit to SimPitHpetClock.pit_stop(clock.pit)
    set blocked to SimPitHpetClock.clock_advance_ns(clock, 1000000)
    expect blocked.ok to be no
    expect blocked.reason to be "stopped"
    expect blocked.nanoseconds to be 0
    expect blocked.ticks to be 0
    expect blocked.clock.advances to be 0
    expect blocked.clock.hpet.elapsed_fs to be 0
    expect blocked.clock.pit.elapsed_ns to be 0
    expect blocked.clock.last_now_ns to be 0
    expect SimPitHpetClock.clock_now_ns(blocked.clock) to be 0

    set advanced to SimPitHpetClock.clock_advance_ns(SimPitHpetClock.clock_new(), 25)
    set stopped to advanced.clock
    set stopped.hpet to SimPitHpetClock.hpet_stop(stopped.hpet)
    set stopped.pit to SimPitHpetClock.pit_stop(stopped.pit)
    set blocked_after to SimPitHpetClock.clock_advance_ns(stopped, 5000000)
    expect blocked_after.ok to be no
    expect blocked_after.reason to be "stopped"
    expect SimPitHpetClock.clock_now_ns(blocked_after.clock) to be 25
    expect blocked_after.clock.advances to be 1
    expect blocked_after.clock.hpet.elapsed_fs to be advanced.clock.hpet.elapsed_fs
    expect blocked_after.clock.pit.elapsed_ns to be 25
    set ticked to SimPitHpetClock.clock_tick(stopped)
    expect ticked.ok to be no
    expect ticked.reason to be "stopped"
end

test "pit-hpet-clock: clock propagates HPET fractional-cap rejection without committing time"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new()
    set near_cap to MAX_ELAPSED_FS - 500000
    set clock_hpet to clock.hpet
    set clock_hpet.elapsed_fs to near_cap
    set clock.hpet to clock_hpet
    set before_ns to floor(near_cap / FS_PER_NS)
    set result to SimPitHpetClock.clock_advance_ns(clock, 1)
    expect result.ok to be no
    expect result.reason to be "too_large"
    expect result.nanoseconds to be before_ns
    expect result.clock.hpet.elapsed_fs to be near_cap
    expect result.clock.pit.elapsed_ns to be 0
    expect result.clock.advances to be 0
    expect result.clock.last_now_ns to be before_ns
    expect SimPitHpetClock.clock_now_ns(result.clock) to be before_ns
    expect SimPitHpetClock.clock_now_ns(result.clock) to be floor(result.clock.hpet.elapsed_fs / FS_PER_NS)

    set zero_ok to SimPitHpetClock.clock_advance_ns(clock, 0)
    expect zero_ok.ok to be yes
    expect zero_ok.clock.hpet.elapsed_fs to be near_cap
end

test "pit-hpet-clock: clock_set_source propagates rebase failures without changing source"
    import SimPitHpetClock
    set clock to SimPitHpetClock.clock_new()
    set clock.source to "pit"
    set clock_pit to clock.pit
    set clock_pit.elapsed_ns to MAX_ELAPSED_NS
    set clock.pit to clock_pit
    set near_cap to MAX_ELAPSED_FS - 500000
    set clock_hpet to clock.hpet
    set clock_hpet.elapsed_fs to near_cap
    set clock.hpet to clock_hpet
    set switched to SimPitHpetClock.clock_set_source(clock, "hpet")
    expect switched.ok to be no
    expect switched.reason to be "too_large"
    expect switched.clock.source to be "pit"
    expect switched.clock.selections to be 0
    expect switched.clock.hpet.elapsed_fs to be near_cap
    expect switched.clock.pit.elapsed_ns to be MAX_ELAPSED_NS
end
