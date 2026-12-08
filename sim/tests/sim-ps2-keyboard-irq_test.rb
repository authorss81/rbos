test "ps2-keyboard-irq: i8042 controller exposes status flags and a draining output buffer"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    expect ctrl.kind to be "i8042"
    expect ctrl.config to be 0
    expect SimPs2Keyboard.controller_status(ctrl) to be 0
    expect SimPs2Keyboard.controller_has_output(ctrl) to be no
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 0
    expect SimPs2Keyboard.controller_irq_line(ctrl) to be 0
    set empty to SimPs2Keyboard.controller_read_data(ctrl)
    expect empty.ok to be no
    expect empty.value to be 0
    expect empty.reason to be "empty"
    set ctrl to empty.controller
    set sent to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect sent.ok to be yes
    expect sent.value to be 28
    expect sent.irq to be 0
    set ctrl to sent.controller
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 1
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_OBF
    set read to SimPs2Keyboard.controller_read_data(ctrl)
    expect read.ok to be yes
    expect read.value to be 28
    set ctrl to read.controller
    expect SimPs2Keyboard.controller_has_output(ctrl) to be no
    expect SimPs2Keyboard.controller_status(ctrl) to be 0
end
test "ps2-keyboard-irq: controller commands self-test config and keyboard enable gate the IRQ line"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set self to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_SELF_TEST)
    expect self.ok to be yes
    expect self.response to be PS2_SELFTEST_OK
    set ctrl to self.controller
    expect ctrl.self_test_ok to be yes
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_OBF + PS2_STATUS_CMD
    set drained to SimPs2Keyboard.controller_read_data(ctrl)
    expect drained.value to be PS2_SELFTEST_OK
    set ctrl to drained.controller
    set iface to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_IFACE_TEST)
    expect iface.response to be PS2_IFACE_OK
    set ctrl to iface.controller
    set iface_read to SimPs2Keyboard.controller_read_data(ctrl)
    expect iface_read.value to be PS2_IFACE_OK
    set ctrl to iface_read.controller
    set cfg_read to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_READ_CONFIG)
    expect cfg_read.reason to be "read_config"
    set ctrl to cfg_read.controller
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_OBF + PS2_STATUS_CMD
    set cfg_value to SimPs2Keyboard.controller_read_data(ctrl)
    expect cfg_value.value to be 0
    set ctrl to cfg_value.controller
    set cfg_write to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_CONFIG)
    expect cfg_write.reason to be "pending_config"
    set ctrl to cfg_write.controller
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_IBF + PS2_STATUS_CMD
    set cfg_apply to SimPs2Keyboard.controller_write_data(ctrl, 1)
    expect cfg_apply.ok to be yes
    expect cfg_apply.reason to be "write_config"
    set ctrl to cfg_apply.controller
    expect ctrl.config to be 1
    expect ctrl.irq_enabled to be yes
    expect ctrl.keyboard_enabled to be yes
    set out_cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_KBD_OUT)
    set ctrl to out_cmd.controller
    set out_data to SimPs2Keyboard.controller_write_data(ctrl, 65)
    expect out_data.reason to be "write_kbd_out"
    expect out_data.controller.irqs to be 1
    set ctrl to out_data.controller
    expect SimPs2Keyboard.controller_irq_line(ctrl) to be 1
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_OBF
    set out_read to SimPs2Keyboard.controller_read_data(ctrl)
    expect out_read.value to be 65
    set ctrl to out_read.controller
    expect SimPs2Keyboard.controller_irq_line(ctrl) to be 0
    set disabled to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_DISABLE_KBD)
    expect disabled.reason to be "keyboard_disabled"
    set ctrl to disabled.controller
    expect ctrl.keyboard_enabled to be no
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_KBD_LOCK + PS2_STATUS_CMD
    set blocked to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect blocked.ok to be no
    expect blocked.reason to be "keyboard_disabled"
    set ctrl to blocked.controller
    set enabled to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_ENABLE_KBD)
    expect enabled.reason to be "keyboard_enabled"
    set ctrl to enabled.controller
    expect ctrl.keyboard_enabled to be yes
    set bad to SimPs2Keyboard.controller_command(ctrl, 250)
    expect bad.ok to be no
    expect bad.reason to be "bad_command"
    expect bad.controller.dropped to be 2
end
test "ps2-keyboard-irq: init handshake self-tests the controller and enables IRQ1"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect kbd.kind to be "ps2-keyboard"
    expect kbd.init to be yes
    expect kbd.self_test to be yes
    expect kbd.interface_ok to be yes
    expect kbd.config to be 1
    expect kbd.controller.config to be 1
    expect kbd.controller.irq_enabled to be yes
    expect kbd.controller.keyboard_enabled to be yes
    expect kbd.controller.self_test_ok to be yes
    expect SimPs2Keyboard.controller_irq_line(kbd.controller) to be 0
    expect SimPs2Keyboard.keyboard_pending(kbd) to be 0
    set stats to SimPs2Keyboard.keyboard_stats(kbd)
    expect stats.scancode_set to be 2
    expect stats.init to be yes
    expect stats.config to be 1
    expect stats.pending to be 0
    expect stats.irq_line to be 0
end
test "ps2-keyboard-irq: set 2 make and break codes produce letters digits punctuation and text"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set typed to SimPs2Keyboard.keyboard_send_bytes(kbd, [22, 30, 38, 37, 46, 54, 61, 62, 70, 69])
    set decoded to SimPs2Keyboard.keyboard_irq(typed.keyboard)
    expect decoded.count to be 10
    expect decoded.text to be "1234567890"
    expect decoded.events[0].name to be "1"
    expect decoded.events[9].name to be "0"
    set letters to SimPs2Keyboard.keyboard_send_bytes(decoded.keyboard, [28, 50, 33, 240, 28, 28, 35, 36])
    set word to SimPs2Keyboard.keyboard_irq(letters.keyboard)
    expect word.text to be "abcade"
    expect word.events[0].pressed to be yes
    expect word.events[3].pressed to be no
    expect word.events[4].name to be "a"
    expect word.events[6].name to be "e"
    set shifted_input to SimPs2Keyboard.keyboard_send_bytes(word.keyboard, [18, 51, 240, 18, 36, 75, 75, 68])
    set hello to SimPs2Keyboard.keyboard_irq(shifted_input.keyboard)
    expect hello.text to be "Hello"
    expect hello.events[1].shift to be yes
    expect hello.events[2].name to be "left_shift"
    expect hello.events[2].pressed to be no
    set control_input to SimPs2Keyboard.keyboard_send_bytes(hello.keyboard, [41, 90, 102, 13, 118])
    set control to SimPs2Keyboard.keyboard_irq(control_input.keyboard)
    expect control.text to be " \n\t"
    expect control.events[0].name to be "space"
    expect control.events[1].name to be "enter"
    expect control.events[2].name to be "backspace"
    expect control.events[2].text to be ""
    expect control.events[3].name to be "tab"
    expect control.events[4].name to be "escape"
end
test "ps2-keyboard-irq: shift caps ctrl alt and lock keys update modifiers and shifted text"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set punct to SimPs2Keyboard.keyboard_send_bytes(kbd, [18, 22, 14, 78, 85, 84, 91, 93, 76, 82, 65, 73, 74])
    set marks to SimPs2Keyboard.keyboard_irq(punct.keyboard)
    expect marks.text to be "!~_+{}|:\"<>?"
    expect marks.events[1].text to be "!"
    expect marks.events[3].text to be "_"
    set ctrl to SimPs2Keyboard.keyboard_send_bytes(marks.keyboard, [240, 18, 20, 28])
    set ctrl_ev to SimPs2Keyboard.keyboard_irq(ctrl.keyboard)
    expect ctrl_ev.text to be ""
    expect ctrl_ev.events[2].ctrl to be yes
    expect ctrl_ev.events[2].text to be ""
    set release_ctrl to SimPs2Keyboard.keyboard_send_bytes(ctrl_ev.keyboard, [240, 20, 28])
    set after_ctrl to SimPs2Keyboard.keyboard_irq(release_ctrl.keyboard)
    expect after_ctrl.text to be "a"
    expect after_ctrl.keyboard.ctrl to be no
    set alt to SimPs2Keyboard.keyboard_send_bytes(after_ctrl.keyboard, [17, 50])
    set alt_ev to SimPs2Keyboard.keyboard_irq(alt.keyboard)
    expect alt_ev.text to be ""
    expect alt_ev.events[1].alt to be yes
    set release_alt to SimPs2Keyboard.keyboard_send_bytes(alt_ev.keyboard, [240, 17, 50])
    set after_alt to SimPs2Keyboard.keyboard_irq(release_alt.keyboard)
    expect after_alt.text to be "b"
    expect after_alt.keyboard.alt to be no
    set caps_on to SimPs2Keyboard.keyboard_send_bytes(after_alt.keyboard, [88, 28])
    set caps_ev to SimPs2Keyboard.keyboard_irq(caps_on.keyboard)
    expect caps_ev.keyboard.caps to be yes
    expect caps_ev.text to be "A"
    expect caps_ev.keyboard.leds to be KBD_LED_CAPS
    expect caps_ev.keyboard.led_writes to be 1
    expect caps_ev.keyboard.controller.pending to be ""
    set caps_off to SimPs2Keyboard.keyboard_send_bytes(caps_ev.keyboard, [240, 88, 88, 28])
    set caps_off_ev to SimPs2Keyboard.keyboard_irq(caps_off.keyboard)
    expect caps_off_ev.keyboard.caps to be no
    expect caps_off_ev.text to be "a"
    expect caps_off_ev.keyboard.led_writes to be 2
    set locks to SimPs2Keyboard.keyboard_send_bytes(caps_off_ev.keyboard, [119, 126])
    set lock_ev to SimPs2Keyboard.keyboard_irq(locks.keyboard)
    expect lock_ev.keyboard.num to be yes
    expect lock_ev.keyboard.scroll to be yes
    expect lock_ev.keyboard.leds to be KBD_LED_SCROLL + KBD_LED_NUM
    expect lock_ev.keyboard.led_writes to be 4
    set mods to SimPs2Keyboard.keyboard_modifiers(lock_ev.keyboard)
    expect mods.shift to be no
    expect mods.ctrl to be no
    expect mods.alt to be no
    expect mods.caps to be no
    expect mods.num to be yes
    expect mods.scroll to be yes
    expect mods.leds to be 3
end
test "ps2-keyboard-irq: extended set 2 navigation keys and extended modifiers decode without text"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set nav to SimPs2Keyboard.keyboard_send_bytes(kbd, [224, 117, 224, 240, 117, 224, 114, 224, 107, 224, 116])
    set nav_ev to SimPs2Keyboard.keyboard_irq(nav.keyboard)
    expect nav_ev.count to be 5
    expect nav_ev.events[0].name to be "up"
    expect nav_ev.events[0].extended to be yes
    expect nav_ev.events[0].pressed to be yes
    expect nav_ev.events[0].text to be ""
    expect nav_ev.events[1].name to be "up"
    expect nav_ev.events[1].pressed to be no
    expect nav_ev.events[2].name to be "down"
    expect nav_ev.events[3].name to be "left"
    expect nav_ev.events[4].name to be "right"
    expect nav_ev.text to be ""
    set others to SimPs2Keyboard.keyboard_send_bytes(nav_ev.keyboard, [224, 108, 224, 105, 224, 112, 224, 113, 224, 125, 224, 122])
    set other_ev to SimPs2Keyboard.keyboard_irq(others.keyboard)
    expect other_ev.events[0].name to be "home"
    expect other_ev.events[1].name to be "end"
    expect other_ev.events[2].name to be "insert"
    expect other_ev.events[3].name to be "delete"
    expect other_ev.events[4].name to be "page_up"
    expect other_ev.events[5].name to be "page_down"
    set rctrl to SimPs2Keyboard.keyboard_send_bytes(other_ev.keyboard, [224, 20, 224, 240, 20])
    set rctrl_ev to SimPs2Keyboard.keyboard_irq(rctrl.keyboard)
    expect rctrl_ev.events[0].name to be "right_ctrl"
    expect rctrl_ev.events[0].ctrl to be yes
    expect rctrl_ev.events[1].ctrl to be no
    expect rctrl_ev.text to be ""
end
test "ps2-keyboard-irq: set 1 legacy scancodes honor the high-bit break flag and E0 prefix"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new_set(1)
    expect kbd.scancode_set to be 1
    set made to SimPs2Keyboard.keyboard_send_bytes(kbd, [30, 158, 42, 30, 170, 30])
    set made_ev to SimPs2Keyboard.keyboard_irq(made.keyboard)
    expect made_ev.text to be "aAa"
    expect made_ev.events[0].name to be "a"
    expect made_ev.events[1].name to be "a"
    expect made_ev.events[1].pressed to be no
    expect made_ev.events[3].text to be "A"
    expect made_ev.events[4].name to be "left_shift"
    expect made_ev.events[4].pressed to be no
    set extras to SimPs2Keyboard.keyboard_send_bytes(made_ev.keyboard, [3, 57, 28, 14, 224, 72, 224, 80, 224, 75, 224, 77])
    set extras_ev to SimPs2Keyboard.keyboard_irq(extras.keyboard)
    expect extras_ev.events[0].name to be "2"
    expect extras_ev.events[1].name to be "space"
    expect extras_ev.events[2].name to be "enter"
    expect extras_ev.events[3].name to be "backspace"
    expect extras_ev.events[4].name to be "up"
    expect extras_ev.events[5].name to be "down"
    expect extras_ev.events[6].name to be "left"
    expect extras_ev.events[7].name to be "right"
    expect extras_ev.text to be "2 \n"
    set shifted to SimPs2Keyboard.keyboard_send_bytes(extras_ev.keyboard, [42, 3, 170])
    set shifted_ev to SimPs2Keyboard.keyboard_irq(shifted.keyboard)
    expect shifted_ev.text to be "@"
end
test "ps2-keyboard-irq: pause prefix is skipped and unknown scancodes are counted"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pause to SimPs2Keyboard.keyboard_send_bytes(kbd, [225, 20, 119, 225, 240, 20, 240, 119])
    set pause_ev to SimPs2Keyboard.keyboard_irq(pause.keyboard)
    expect pause_ev.count to be 0
    expect pause_ev.text to be ""
    expect pause_ev.keyboard.unknown to be 0
    expect pause_ev.keyboard.pause_remaining to be 0
    set after_pause to SimPs2Keyboard.keyboard_send_bytes(pause_ev.keyboard, [28])
    set after_ev to SimPs2Keyboard.keyboard_irq(after_pause.keyboard)
    expect after_ev.text to be "a"
    set set1 to SimPs2Keyboard.keyboard_new_set(1)
    set set1_pause to SimPs2Keyboard.keyboard_send_bytes(set1, [225, 29, 69, 225, 157, 197])
    set set1_pause_ev to SimPs2Keyboard.keyboard_irq(set1_pause.keyboard)
    expect set1_pause_ev.count to be 0
    expect set1_pause_ev.text to be ""
    expect set1_pause_ev.keyboard.unknown to be 0
    set set1_after to SimPs2Keyboard.keyboard_send_bytes(set1_pause_ev.keyboard, [30])
    set set1_after_ev to SimPs2Keyboard.keyboard_irq(set1_after.keyboard)
    expect set1_after_ev.text to be "a"
    set unknown to SimPs2Keyboard.keyboard_send_bytes(after_ev.keyboard, [0])
    set unknown_ev to SimPs2Keyboard.keyboard_irq(unknown.keyboard)
    expect unknown_ev.events[0].name to be "unknown"
    expect unknown_ev.text to be ""
    expect unknown_ev.keyboard.unknown to be 1
end
test "ps2-keyboard-irq: pending scancode raises IRQ1 through the controller and a handler services it"
    import SimPs2Keyboard
    import SimIrqTimer
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set irq to SimIrqTimer.irq_new()
    set reg to SimIrqTimer.irq_register(irq, PS2_IRQ_KEYBOARD, "keyboard")
    expect reg.ok to be yes
    expect reg.vector to be PS2_VECTOR_KEYBOARD
    set irq to reg.controller
    set route to SimIrqTimer.irq_route(irq, PS2_IRQ_KEYBOARD, -1, 0)
    expect route.ok to be yes
    set irq to route.controller
    expect SimIrqTimer.pic_is_masked(irq.pic, PS2_IRQ_KEYBOARD) to be no
    set first to SimPs2Keyboard.keyboard_send(kbd, 18)
    expect first.ok to be yes
    expect first.irq to be 1
    expect first.keyboard.irqs to be 1
    expect SimPs2Keyboard.keyboard_has_irq(first.keyboard) to be 1
    set second to SimPs2Keyboard.keyboard_send(first.keyboard, 28)
    expect second.irq to be 1
    expect second.keyboard.irqs to be 1
    expect SimPs2Keyboard.keyboard_pending(second.keyboard) to be 2
    set raised to SimIrqTimer.irq_raise(irq, PS2_IRQ_KEYBOARD)
    expect raised.ok to be yes
    expect raised.irq to be PS2_IRQ_KEYBOARD
    expect raised.vector to be PS2_VECTOR_KEYBOARD
    expect raised.handler to be "keyboard"
    expect raised.controller.handlers[PS2_IRQ_KEYBOARD].count to be 1
    set irq to raised.controller
    set serviced to SimPs2Keyboard.keyboard_irq(second.keyboard)
    expect serviced.count to be 2
    expect serviced.text to be "A"
    expect serviced.events[0].name to be "left_shift"
    expect serviced.events[1].name to be "a"
    expect serviced.events[1].text to be "A"
    expect SimPs2Keyboard.keyboard_pending(serviced.keyboard) to be 0
    expect SimPs2Keyboard.keyboard_has_irq(serviced.keyboard) to be 0
    expect serviced.keyboard.handled to be 1
    set completed to SimIrqTimer.irq_complete(irq, PS2_IRQ_KEYBOARD)
    expect completed.ok to be yes
    expect completed.controller.eois to be 1
    expect completed.controller.pic.eois to be 1
    expect SimPs2Keyboard.keyboard_stats(serviced.keyboard).irqs to be 2
end
test "ps2-keyboard-irq: character queue supports read_char read_line and buffer clearing"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set typed to SimPs2Keyboard.keyboard_send_bytes(kbd, [67, 43, 90])
    set line_ev to SimPs2Keyboard.keyboard_irq(typed.keyboard)
    expect line_ev.text to be "if\n"
    expect line_ev.keyboard.typed to be "if\n"
    set line to SimPs2Keyboard.keyboard_read_line(line_ev.keyboard)
    expect line.ok to be yes
    expect line.text to be "if\n"
    expect line.keyboard.reads to be 3
    expect SimPs2Keyboard.keyboard_read_line(line.keyboard).ok to be no
    set chars to SimPs2Keyboard.keyboard_send_bytes(line.keyboard, [51, 67])
    set chars_ev to SimPs2Keyboard.keyboard_irq(chars.keyboard)
    expect chars_ev.text to be "hi"
    set h to SimPs2Keyboard.keyboard_read_char(chars_ev.keyboard)
    expect h.ok to be yes
    expect h.text to be "h"
    set i to SimPs2Keyboard.keyboard_read_char(h.keyboard)
    expect i.text to be "i"
    set empty to SimPs2Keyboard.keyboard_read_char(i.keyboard)
    expect empty.ok to be no
    expect empty.text to be ""
    expect empty.reason to be "empty"
    expect empty.keyboard.reads to be 5
    set cleared to SimPs2Keyboard.keyboard_clear_buffer(empty.keyboard)
    expect cleared.queue to be []
    expect cleared.typed to be ""
    expect cleared.events to be []
    expect cleared.last_event to be nothing
    expect SimPs2Keyboard.keyboard_stats(cleared).events to be 0
    expect SimPs2Keyboard.keyboard_stats(cleared).makes to be 5
    expect SimPs2Keyboard.keyboard_stats(cleared).breaks to be 0
    set flushed to SimPs2Keyboard.keyboard_flush(cleared)
    expect flushed.events to be []
    expect flushed.queue to be []
    expect flushed.typed to be ""
    expect flushed.last_event to be nothing
    expect SimPs2Keyboard.keyboard_stats(flushed).events to be 0
end
test "ps2-keyboard-irq: machine wrapper carries the keyboard IRQ vector and port numbers"
    import SimPs2Keyboard
    set machine to SimPs2Keyboard.keyboard_machine_new()
    expect machine.kind to be "ps2-keyboard-machine"
    expect machine.irq to be 1
    expect machine.vector to be 33
    expect machine.data_port to be 96
    expect machine.status_port to be 100
    expect machine.command_port to be 100
    expect machine.mouse_irq to be 12
    expect machine.irqs to be 0
    expect machine.keyboard.init to be yes
    expect machine.keyboard.config to be 1
end
test "ps2-keyboard-irq: controller output is single-byte bounded and reports overrun edges"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set cfg_cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_CONFIG)
    set cfg to SimPs2Keyboard.controller_write_data(cfg_cmd.controller, 1)
    expect cfg.ok to be yes
    set ctrl to cfg.controller
    expect ctrl.irq_enabled to be yes
    set first to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect first.ok to be yes
    expect first.value to be 28
    expect first.irq to be 1
    expect first.controller.irqs to be 1
    set second to SimPs2Keyboard.controller_receive(first.controller, 29)
    expect second.ok to be no
    expect second.reason to be "overrun"
    expect second.value to be 0
    expect second.irq to be 1
    expect second.controller.irqs to be 1
    expect second.controller.overrun to be yes
    expect SimPs2Keyboard.controller_pending_output(second.controller) to be 1
    expect SimPs2Keyboard.controller_status(second.controller) to be PS2_STATUS_OBF + PS2_STATUS_OVERRUN
    set read to SimPs2Keyboard.controller_read_data(second.controller)
    expect read.value to be 28
    expect read.controller.overrun to be no
    expect SimPs2Keyboard.controller_status(read.controller) to be 0
    set flood to SimPs2Keyboard.controller_new()
    set i to 0
    while i < 1000
        set flood_result to SimPs2Keyboard.controller_receive(flood, i % 256)
        set flood to flood_result.controller
        set i to i + 1
    end
    expect SimPs2Keyboard.controller_pending_output(flood) to be 1
    expect flood.dropped to be 999
    expect flood.overrun to be yes
end
test "ps2-keyboard-irq: byte normalization rejects nil negatives and out of range values"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set bad to SimPs2Keyboard.controller_receive(ctrl, -5)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.value to be 0
    expect bad.controller.dropped to be 1
    set nil_byte to SimPs2Keyboard.controller_receive(bad.controller, nothing)
    expect nil_byte.ok to be no
    expect nil_byte.reason to be "bad_byte"
    set high to SimPs2Keyboard.controller_receive(nil_byte.controller, 256)
    expect high.ok to be no
    expect high.reason to be "bad_byte"
    set good to SimPs2Keyboard.controller_receive(high.controller, 255)
    expect good.ok to be yes
    expect good.value to be 255
    set kbd to SimPs2Keyboard.keyboard_new()
    set kbad to SimPs2Keyboard.keyboard_decode(kbd, -1)
    expect kbad.ok to be no
    expect kbad.reason to be "bad_byte"
    expect kbad.event to be nothing
    set knil to SimPs2Keyboard.keyboard_decode(kbad.keyboard, nothing)
    expect knil.ok to be no
    expect knil.reason to be "bad_byte"
    set pending to SimPs2Keyboard.controller_command(SimPs2Keyboard.controller_new(), PS2_CMD_WRITE_CONFIG)
    set wbad to SimPs2Keyboard.controller_write_data(pending.controller, -1)
    expect wbad.ok to be no
    expect wbad.reason to be "bad_byte"
    expect wbad.controller.pending to be "write_config"
    expect wbad.controller.config to be 0
    set wok to SimPs2Keyboard.controller_write_data(wbad.controller, 1)
    expect wok.ok to be yes
    expect wok.controller.config to be 1
end
test "ps2-keyboard-irq: LED writes defer while busy and never claim success when disabled"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set busy to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_WRITE_CONFIG)
    set kbd.controller to busy.controller
    set press to SimPs2Keyboard.keyboard_send(kbd, 88)
    set pressed to SimPs2Keyboard.keyboard_irq(press.keyboard)
    expect pressed.keyboard.caps to be yes
    expect pressed.keyboard.leds to be 0
    expect pressed.keyboard.led_writes to be 0
    expect pressed.keyboard.led_pending to be yes
    expect pressed.keyboard.controller.config to be 1
    expect pressed.keyboard.controller.pending to be "write_config"
    set finish to SimPs2Keyboard.controller_write_data(pressed.keyboard.controller, 1)
    expect finish.ok to be yes
    expect finish.controller.pending to be ""
    set waiting to pressed.keyboard
    set waiting.controller to finish.controller
    set synced to SimPs2Keyboard.keyboard_sync_leds(waiting)
    expect synced.leds to be KBD_LED_CAPS
    expect synced.led_writes to be 1
    expect synced.led_pending to be no
    expect synced.controller.pending to be ""
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set disabled to SimPs2Keyboard.controller_command(kbd2.controller, PS2_CMD_DISABLE_KBD)
    set kbd2.controller to disabled.controller
    set decoded to SimPs2Keyboard.keyboard_decode(kbd2, 88)
    expect decoded.keyboard.caps to be yes
    expect decoded.keyboard.leds to be 0
    expect decoded.keyboard.led_writes to be 0
    expect decoded.keyboard.led_pending to be yes
    expect decoded.keyboard.controller.pending to be ""
    set enabled to SimPs2Keyboard.controller_command(decoded.keyboard.controller, PS2_CMD_ENABLE_KBD)
    set wake to decoded.keyboard
    set wake.controller to enabled.controller
    set synced2 to SimPs2Keyboard.keyboard_sync_leds(wake)
    expect synced2.leds to be KBD_LED_CAPS
    expect synced2.led_writes to be 1
    expect synced2.led_pending to be no
end
test "ps2-keyboard-irq: read_line preserves partial lines until the newline arrives"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set typed to SimPs2Keyboard.keyboard_send_bytes(kbd, [28, 50])
    set ev to SimPs2Keyboard.keyboard_irq(typed.keyboard)
    expect ev.text to be "ab"
    set partial to SimPs2Keyboard.keyboard_read_line(ev.keyboard)
    expect partial.ok to be no
    expect partial.reason to be "partial"
    expect partial.text to be ""
    expect length(partial.keyboard.queue) to be 2
    expect partial.keyboard.reads to be 0
    set more to SimPs2Keyboard.keyboard_send_bytes(partial.keyboard, [90])
    set more_ev to SimPs2Keyboard.keyboard_irq(more.keyboard)
    set line to SimPs2Keyboard.keyboard_read_line(more_ev.keyboard)
    expect line.ok to be yes
    expect line.text to be "ab\n"
    expect line.keyboard.reads to be 3
    expect length(line.keyboard.queue) to be 0
    expect SimPs2Keyboard.keyboard_read_line(line.keyboard).reason to be "empty"
end
test "ps2-keyboard-irq: send_bytes reports drops and the inbox is bounded under flood"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set disabled to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_DISABLE_KBD)
    set blocked to kbd
    set blocked.controller to disabled.controller
    set refused to SimPs2Keyboard.keyboard_send_bytes(blocked, [28, 50])
    expect refused.ok to be no
    expect refused.dropped to be 2
    expect length(refused.results) to be 2
    expect refused.results[0].ok to be no
    expect refused.results[0].reason to be "keyboard_disabled"
    expect refused.results[1].reason to be "keyboard_disabled"
    set live to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set holder to SimPs2Keyboard.keyboard_send(live, 28)
    set flood to []
    repeat 400 times
        set flood to push(flood, 50)
    end
    set flooded to SimPs2Keyboard.keyboard_send_bytes(holder.keyboard, flood)
    expect flooded.ok to be no
    expect length(flooded.keyboard.inbox) to be 256
    expect flooded.dropped to be 144
    expect flooded.keyboard.dropped to be 144
    expect SimPs2Keyboard.controller_pending_output(flooded.keyboard.controller) to be 1
end
test "ps2-keyboard-irq: controller reset clears state and emits ACK then BAT"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set cfg_cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_CONFIG)
    set cfg to SimPs2Keyboard.controller_write_data(cfg_cmd.controller, 1)
    set ctrl to cfg.controller
    set disabled to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_DISABLE_KBD)
    set ctrl to disabled.controller
    expect ctrl.keyboard_enabled to be no
    set reset to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_RESET)
    expect reset.ok to be yes
    expect reset.response to be PS2_ACK
    expect reset.reason to be "reset"
    set ctrl to reset.controller
    expect ctrl.config to be 0
    expect ctrl.pending to be ""
    expect ctrl.keyboard_enabled to be yes
    expect ctrl.irq_enabled to be no
    expect ctrl.self_test_ok to be yes
    expect ctrl.bat_pending to be yes
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 2
    set ack to SimPs2Keyboard.controller_read_data(ctrl)
    expect ack.value to be PS2_ACK
    expect ack.controller.bat_pending to be no
    expect SimPs2Keyboard.controller_pending_output(ack.controller) to be 1
    set bat to SimPs2Keyboard.controller_read_data(ack.controller)
    expect bat.value to be PS2_BAT
    expect SimPs2Keyboard.controller_pending_output(bat.controller) to be 0
    set unsupported to SimPs2Keyboard.controller_command(SimPs2Keyboard.controller_new(), PS2_CMD_WRITE_KBD_IN)
    expect unsupported.ok to be no
    expect unsupported.reason to be "unsupported_command"
end
test "ps2-keyboard-irq: spurious IRQ calls and malformed prefixes do not corrupt state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new()
    set empty to SimPs2Keyboard.keyboard_irq(kbd)
    expect empty.keyboard.handled to be 0
    expect empty.count to be 0
    set ext to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_EXTENDED)
    expect ext.reason to be "extended"
    expect ext.keyboard.extended to be yes
    set malformed to SimPs2Keyboard.keyboard_decode(ext.keyboard, PS2_PREFIX_PAUSE)
    expect malformed.reason to be "pause"
    expect malformed.keyboard.extended to be no
    expect malformed.keyboard.pause_remaining to be 7
    set cur to malformed.keyboard
    set i to 0
    while i < 7
        set skipped to SimPs2Keyboard.keyboard_decode(cur, 0)
        set cur to skipped.keyboard
        set i to i + 1
    end
    expect cur.pause_remaining to be 0
    set after to SimPs2Keyboard.keyboard_decode(cur, 28)
    expect after.ok to be yes
    expect after.event.name to be "a"
    expect after.event.extended to be no
end
test "ps2-keyboard-irq: LED sync defers while the controller output buffer is occupied"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.caps to yes
    set out to SimPs2Keyboard.controller_receive(kbd.controller, 88)
    expect out.ok to be yes
    set kbd.controller to out.controller
    expect SimPs2Keyboard.controller_has_output(kbd.controller) to be yes
    set deferred to SimPs2Keyboard.keyboard_sync_leds(kbd)
    expect deferred.leds to be 0
    expect deferred.led_writes to be 0
    expect deferred.led_pending to be yes
    expect deferred.controller.pending to be ""
    set drained to SimPs2Keyboard.controller_read_data(deferred.controller)
    expect drained.value to be 88
    set ready to deferred
    set ready.controller to drained.controller
    set synced to SimPs2Keyboard.keyboard_sync_leds(ready)
    expect synced.leds to be KBD_LED_CAPS
    expect synced.led_writes to be 1
    expect synced.led_pending to be no
end
test "ps2-keyboard-irq: flush cancels an in-flight controller command and stale output"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pending to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_WRITE_CONFIG)
    expect pending.controller.pending to be "write_config"
    set out to SimPs2Keyboard.controller_receive(pending.controller, 28)
    expect out.ok to be yes
    set kbd.controller to out.controller
    expect SimPs2Keyboard.controller_pending_output(kbd.controller) to be 1
    set flushed to SimPs2Keyboard.keyboard_flush(kbd)
    expect flushed.controller.pending to be ""
    expect flushed.controller.out to be []
    expect flushed.controller.bat_pending to be no
    expect flushed.controller.last_was_command to be no
    expect SimPs2Keyboard.controller_pending_output(flushed.controller) to be 0
    set write to SimPs2Keyboard.controller_write_data(flushed.controller, 1)
    expect write.ok to be yes
    expect write.reason to be "keyboard_command"
    expect write.controller.pending to be ""
    expect write.controller.config to be 1
end
test "ps2-keyboard-irq: read_line returns one queued line at a time and leaves the remainder"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set typed to SimPs2Keyboard.keyboard_send_bytes(kbd, [28, 90, 50, 90])
    set ev to SimPs2Keyboard.keyboard_irq(typed.keyboard)
    expect ev.text to be "a\nb\n"
    set first to SimPs2Keyboard.keyboard_read_line(ev.keyboard)
    expect first.ok to be yes
    expect first.text to be "a\n"
    expect first.keyboard.reads to be 2
    set second to SimPs2Keyboard.keyboard_read_line(first.keyboard)
    expect second.ok to be yes
    expect second.text to be "b\n"
    expect second.keyboard.reads to be 4
    set empty to SimPs2Keyboard.keyboard_read_line(second.keyboard)
    expect empty.ok to be no
    expect empty.reason to be "empty"
end
test "ps2-keyboard-irq: set 1 extended break uses the high-bit flag without phantom make events"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new_set(1)
    set nav to SimPs2Keyboard.keyboard_send_bytes(kbd, [224, 75, 224, 203])
    set nav_ev to SimPs2Keyboard.keyboard_irq(nav.keyboard)
    expect nav_ev.count to be 2
    expect nav_ev.events[0].name to be "left"
    expect nav_ev.events[0].pressed to be yes
    expect nav_ev.events[0].extended to be yes
    expect nav_ev.events[1].name to be "left"
    expect nav_ev.events[1].pressed to be no
    expect nav_ev.events[1].extended to be yes
    expect nav_ev.text to be ""
end
test "ps2-keyboard-irq: lone pause prefixes resync so the next real key is recovered"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new()
    set lone to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_PAUSE)
    expect lone.reason to be "pause"
    expect lone.keyboard.pause_remaining to be 7
    set recovered to SimPs2Keyboard.keyboard_decode(lone.keyboard, 28)
    expect recovered.ok to be yes
    expect recovered.event.name to be "a"
    expect recovered.text to be "a"
    expect recovered.keyboard.pause_remaining to be 0
    expect length(recovered.keyboard.pause_expected) to be 0
    set partial to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_PAUSE)
    set matched to SimPs2Keyboard.keyboard_decode(partial.keyboard, 20)
    expect matched.reason to be "skipped"
    expect matched.keyboard.pause_remaining to be 6
    set resynced to SimPs2Keyboard.keyboard_decode(matched.keyboard, 28)
    expect resynced.event.name to be "a"
    expect resynced.text to be "a"
    expect resynced.keyboard.pause_remaining to be 0
    set set1 to SimPs2Keyboard.keyboard_new_set(1)
    set lone1 to SimPs2Keyboard.keyboard_decode(set1, PS2_PREFIX_PAUSE)
    expect lone1.keyboard.pause_remaining to be 5
    set recovered1 to SimPs2Keyboard.keyboard_decode(lone1.keyboard, 30)
    expect recovered1.event.name to be "a"
    expect recovered1.text to be "a"
    expect recovered1.keyboard.pause_remaining to be 0
end
test "ps2-keyboard-irq: clear_buffer resets partial parser state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new()
    set brk to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_BREAK_SET2)
    expect brk.keyboard.break_pending to be yes
    set cleared to SimPs2Keyboard.keyboard_clear_buffer(brk.keyboard)
    expect cleared.break_pending to be no
    expect cleared.extended to be no
    expect cleared.pause_remaining to be 0
    expect length(cleared.pause_expected) to be 0
    set key to SimPs2Keyboard.keyboard_decode(cleared, 28)
    expect key.ok to be yes
    expect key.event.name to be "a"
    expect key.event.pressed to be yes
    expect key.text to be "a"
    set ext to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_EXTENDED)
    expect ext.keyboard.extended to be yes
    set cleared_ext to SimPs2Keyboard.keyboard_clear_buffer(ext.keyboard)
    expect cleared_ext.extended to be no
    set after_ext to SimPs2Keyboard.keyboard_decode(cleared_ext, 28)
    expect after_ext.event.name to be "a"
    expect after_ext.event.extended to be no
    set paused to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_PAUSE)
    expect paused.keyboard.pause_remaining to be 7
    set cleared_pause to SimPs2Keyboard.keyboard_clear_buffer(paused.keyboard)
    expect cleared_pause.pause_remaining to be 0
    expect length(cleared_pause.pause_expected) to be 0
    set after_pause to SimPs2Keyboard.keyboard_decode(cleared_pause, 28)
    expect after_pause.event.name to be "a"
end
test "ps2-keyboard-irq: controller reset responses are consumed instead of decoded as keys"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set reset to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_RESET)
    expect reset.ok to be yes
    expect reset.reason to be "reset"
    set kbd.controller to reset.controller
    set drained to SimPs2Keyboard.keyboard_irq(kbd)
    expect drained.count to be 0
    expect drained.text to be ""
    expect length(drained.events) to be 0
    expect drained.keyboard.unknown to be 0
    expect SimPs2Keyboard.controller_pending_output(drained.keyboard.controller) to be 0
    set press to SimPs2Keyboard.keyboard_send(drained.keyboard, 28)
    expect press.ok to be yes
    set after to SimPs2Keyboard.keyboard_irq(press.keyboard)
    expect after.count to be 1
    expect after.text to be "a"
    expect after.keyboard.unknown to be 0
end
test "ps2-keyboard-irq: keypad digits and operators decode in both scancode sets"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set digits to SimPs2Keyboard.keyboard_send_bytes(kbd, [105, 114, 122, 107, 115, 116, 108, 117, 125, 112])
    set digits_ev to SimPs2Keyboard.keyboard_irq(digits.keyboard)
    expect digits_ev.text to be "1234567890"
    expect digits_ev.events[0].name to be "keypad_1"
    expect digits_ev.events[9].name to be "keypad_0"
    set ops to SimPs2Keyboard.keyboard_send_bytes(digits_ev.keyboard, [113, 121, 123, 124])
    set ops_ev to SimPs2Keyboard.keyboard_irq(ops.keyboard)
    expect ops_ev.text to be ".+-*"
    expect ops_ev.events[0].name to be "keypad_decimal"
    expect ops_ev.events[1].name to be "keypad_add"
    expect ops_ev.events[2].name to be "keypad_sub"
    expect ops_ev.events[3].name to be "keypad_mul"
    set set1 to SimPs2Keyboard.keyboard_new_set(1)
    set numlock to SimPs2Keyboard.keyboard_send_bytes(set1, [69])
    set num_ev to SimPs2Keyboard.keyboard_irq(numlock.keyboard)
    expect num_ev.keyboard.num to be yes
    set kp1 to SimPs2Keyboard.keyboard_send_bytes(num_ev.keyboard, [79, 80, 81, 83])
    set kp1_ev to SimPs2Keyboard.keyboard_irq(kp1.keyboard)
    expect kp1_ev.text to be "123."
    expect kp1_ev.events[0].name to be "keypad_1"
    expect kp1_ev.events[3].name to be "keypad_decimal"
end
test "ps2-keyboard-irq: fractional bytes are rejected instead of truncated"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set bad_recv to SimPs2Keyboard.controller_receive(ctrl, 1.9)
    expect bad_recv.ok to be no
    expect bad_recv.reason to be "bad_byte"
    expect bad_recv.controller.dropped to be 1
    set pending to SimPs2Keyboard.controller_command(SimPs2Keyboard.controller_new(), PS2_CMD_WRITE_CONFIG)
    set bad_write to SimPs2Keyboard.controller_write_data(pending.controller, 2.5)
    expect bad_write.ok to be no
    expect bad_write.reason to be "bad_byte"
    expect bad_write.controller.pending to be "write_config"
    set push to SimPs2Keyboard.controller_try_push_output(SimPs2Keyboard.controller_new(), 3.2)
    expect push.ok to be no
    expect push.reason to be "bad_byte"
    set kbd to SimPs2Keyboard.keyboard_new()
    set bad_decode to SimPs2Keyboard.keyboard_decode(kbd, 28.7)
    expect bad_decode.ok to be no
    expect bad_decode.reason to be "bad_byte"
    set ok_integral to SimPs2Keyboard.keyboard_decode(kbd, 28.0)
    expect ok_integral.ok to be yes
    expect ok_integral.event.name to be "a"
end
test "ps2-keyboard-irq: invalid scancode sets are flagged instead of silently coerced"
    import SimPs2Keyboard
    set bad to SimPs2Keyboard.keyboard_new_set(3)
    expect bad.set_error to be yes
    expect bad.ok to be no
    expect bad.reason to be "bad_scancode_set"
    set checked_bad to SimPs2Keyboard.keyboard_new_set_checked(3)
    expect checked_bad.ok to be no
    expect checked_bad.reason to be "bad_scancode_set"
    expect checked_bad.keyboard.set_error to be yes
    set checked_nil to SimPs2Keyboard.keyboard_new_set_checked(nothing)
    expect checked_nil.ok to be no
    expect checked_nil.reason to be "bad_scancode_set"
    set checked_one to SimPs2Keyboard.keyboard_new_set_checked(1)
    expect checked_one.ok to be yes
    expect checked_one.keyboard.scancode_set to be 1
    expect checked_one.keyboard.set_error to be no
    set checked_two to SimPs2Keyboard.keyboard_new_set_checked(2)
    expect checked_two.ok to be yes
    expect checked_two.keyboard.scancode_set to be 2
end
test "ps2-keyboard-irq: bytes rejected while draining the inbox count as keyboard drops"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set first to SimPs2Keyboard.keyboard_send(kbd, 28)
    expect length(first.keyboard.inbox) to be 0
    set second to SimPs2Keyboard.keyboard_send(first.keyboard, 50)
    expect length(second.keyboard.inbox) to be 1
    set disabled to SimPs2Keyboard.controller_command(second.keyboard.controller, PS2_CMD_DISABLE_KBD)
    set blocked to second.keyboard
    set blocked.controller to disabled.controller
    expect blocked.dropped to be 0
    set serviced to SimPs2Keyboard.keyboard_irq(blocked)
    expect serviced.keyboard.dropped to be 1
    expect length(serviced.keyboard.inbox) to be 0
    expect serviced.count to be 1
    expect serviced.text to be "a"
end
test "ps2-keyboard-irq: init only succeeds when the full handshake completes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new()
    set pre to SimPs2Keyboard.controller_receive(kbd.controller, 1)
    expect pre.ok to be yes
    set kbd.controller to pre.controller
    set failed to SimPs2Keyboard.keyboard_init(kbd)
    expect failed.init to be no
    expect failed.init_reason to be "self_test"
    expect failed.self_test to be no
    expect SimPs2Keyboard.keyboard_stats(failed).init_reason to be "self_test"
    set healthy to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect healthy.init to be yes
    expect healthy.init_reason to be "ok"
end
test "ps2-keyboard-irq: controller aliases status stats and push helpers stay in sync"
    import SimPs2Keyboard
    set a to SimPs2Keyboard.new_controller()
    set b to SimPs2Keyboard.ps2_new()
    expect a.kind to be "i8042"
    expect b.kind to be "i8042"
    set status to SimPs2Keyboard.controller_read_status(a)
    expect status.ok to be yes
    expect status.value to be 0
    expect status.controller.reads to be 1
    set pushed to SimPs2Keyboard.controller_try_push_output(status.controller, 28)
    expect pushed.ok to be yes
    expect pushed.value to be 28
    expect pushed.controller.response_flags[0] to be no
    set stats to SimPs2Keyboard.controller_stats(pushed.controller)
    expect stats.pending_output to be 1
    expect stats.reads to be 1
    expect stats.dropped to be 0
    set overrun to SimPs2Keyboard.controller_try_push_output(pushed.controller, 29)
    expect overrun.ok to be no
    expect overrun.reason to be "overrun"
    expect overrun.controller.dropped to be 1
    set bad_push to SimPs2Keyboard.controller_try_push_output(SimPs2Keyboard.controller_new(), nothing)
    expect bad_push.ok to be no
    expect bad_push.reason to be "bad_byte"
end
test "ps2-keyboard-irq: keyboard_deliver forwards directly or queues while the controller is busy"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set direct to SimPs2Keyboard.keyboard_deliver(kbd, 28)
    expect direct.ok to be yes
    expect direct.reason to be "ok"
    expect direct.value to be 28
    expect SimPs2Keyboard.controller_pending_output(direct.keyboard.controller) to be 1
    set queued to SimPs2Keyboard.keyboard_deliver(direct.keyboard, 50)
    expect queued.ok to be yes
    expect queued.reason to be "queued"
    expect length(queued.keyboard.inbox) to be 1
    set bad to SimPs2Keyboard.keyboard_deliver(queued.keyboard, nothing)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.keyboard.dropped to be 1
end
test "ps2-keyboard-irq: send_bytes rejects non-list payloads without crashing"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new()
    set bad to SimPs2Keyboard.keyboard_send_bytes(kbd, nothing)
    expect bad.ok to be no
    expect bad.reason to be "bad_bytes"
    expect bad.dropped to be 1
    expect bad.keyboard.dropped to be 1
    expect length(bad.sent) to be 0
    set scalar to SimPs2Keyboard.keyboard_send_bytes(bad.keyboard, 28)
    expect scalar.ok to be no
    expect scalar.reason to be "bad_bytes"
    expect scalar.keyboard.dropped to be 2
    set text to SimPs2Keyboard.keyboard_send_bytes(scalar.keyboard, "abc")
    expect text.ok to be no
    expect text.reason to be "bad_bytes"
end
