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
