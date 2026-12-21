module SimPs2Keyboard
    constant PS2_DATA_PORT to 96
    constant PS2_STATUS_PORT to 100
    constant PS2_COMMAND_PORT to 100
    constant PS2_IRQ_KEYBOARD to 1
    constant PS2_IRQ_MOUSE to 12
    constant PS2_VECTOR_KEYBOARD to 33
    constant PS2_STATUS_OBF to 1
    constant PS2_STATUS_IBF to 2
    constant PS2_STATUS_SYS to 4
    constant PS2_STATUS_CMD to 8
    constant PS2_STATUS_KBD_LOCK to 16
    constant PS2_STATUS_OVERRUN to 64
    constant PS2_OUT_CAP to 1
    constant PS2_KBD_INBOX_CAP to 256
    constant PS2_KBD_SEND_CAP to 4096
    constant PS2_EVENT_CAP to 4096
    constant PS2_QUEUE_CAP to 4096
    constant PS2_QUEUE_ENTRY_CAP to 16
    constant PS2_MASK_CAP to 9007199254740991
    constant PS2_BIT_INDEX_MAX to 52
    constant PS2_SCAN_CAP to 4096
    constant PS2_TYPED_CAP to 65536
    constant PS2_PAUSE_CAP to 8
    constant PS2_REPLAY_CAP to 4096
    constant PS2_REPLAY_BUF_CAP to 64
    constant PS2_CMD_READ_CONFIG to 32
    constant PS2_CMD_WRITE_CONFIG to 96
    constant PS2_CMD_SELF_TEST to 170
    constant PS2_CMD_IFACE_TEST to 171
    constant PS2_CMD_DISABLE_KBD to 173
    constant PS2_CMD_ENABLE_KBD to 174
    constant PS2_CMD_WRITE_KBD_OUT to 210
    constant PS2_CMD_WRITE_AUX_OUT to 211
    constant PS2_CMD_WRITE_KBD_IN to 212
    constant PS2_CMD_RESET to 255
    constant PS2_ACK to 250
    constant PS2_BAT to 170
    constant PS2_SELFTEST_OK to 85
    constant PS2_IFACE_OK to 0
    constant PS2_SCANCODE_SET to 2
    constant PS2_PREFIX_EXTENDED to 224
    constant PS2_PREFIX_EXTENDED_SET1 to 224
    constant PS2_PREFIX_BREAK_SET2 to 240
    constant PS2_PREFIX_PAUSE to 225
    constant KBD_LED_SCROLL to 1
    constant KBD_LED_NUM to 2
    constant KBD_LED_CAPS to 4
    constant PS2_ATTEST_MODE to "checksum-only"
    constant PS2_CHECKSUM_DOMAIN to "rbos-ps2-i8042-checksum-v1"
    constant PS2_CHECKSUM_MSG_CAP to 65536
    constant PK_SET2_NAMES to ["", "f9", "", "f5", "f3", "f1", "f2", "f12", "", "f10", "f8", "f6", "f4", "tab", "`", "", "", "left_alt", "left_shift", "", "left_ctrl", "q", "1", "", "", "", "z", "s", "a", "w", "2", "", "", "c", "x", "d", "e", "4", "3", "", "", "space", "v", "f", "t", "r", "5", "", "", "n", "b", "h", "g", "y", "6", "", "", "", "m", "j", "u", "7", "8", "", "", ",", "k", "i", "o", "0", "9", "", "", ".", "/", "l", ";", "p", "-", "", "", "", "'", "", "[", "=", "", "", "caps_lock", "right_shift", "enter", "]", "", "\\", "", "", "", "", "", "", "", "", "backspace", "", "", "keypad_1", "", "keypad_4", "keypad_7", "", "", "", "keypad_0", "keypad_decimal", "keypad_2", "keypad_5", "keypad_6", "keypad_8", "escape", "num_lock", "f11", "keypad_add", "keypad_3", "keypad_sub", "keypad_mul", "keypad_9", "scroll_lock", ""]
    constant PK_SET1_KEYPAD_NAMES to ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_7", "keypad_8", "keypad_9", "", "keypad_4", "keypad_5", "keypad_6", "", "keypad_1", "keypad_2", "keypad_3", "keypad_0", "keypad_decimal", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""]
    constant PK_SET2_EXT_NAMES to ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "right_alt", "", "", "right_ctrl", "", "", "", "", "", "", "", "", "", "", "left_gui", "", "", "", "", "", "", "", "right_gui", "", "", "", "", "", "", "", "menu", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_div", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_enter", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "end", "", "left", "home", "", "", "", "insert", "delete", "down", "clear", "right", "up", "", "", "", "", "page_down", "", "print_screen", "page_up", "", ""]
    constant PK_SET1_NAMES to ["", "escape", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "backspace", "tab", "q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "[", "]", "enter", "left_ctrl", "a", "s", "d", "f", "g", "h", "j", "k", "l", ";", "'", "`", "left_shift", "\\", "z", "x", "c", "v", "b", "n", "m", ",", ".", "/", "right_shift", "keypad_mul", "left_alt", "space", "caps_lock", "f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8", "f9", "f10", "num_lock", "scroll_lock", "home", "up", "page_up", "keypad_sub", "left", "clear", "right", "keypad_add", "end", "down", "page_down", "insert", "delete", "", "", "", "f11", "f12", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""]
    constant PK_SET1_EXT_NAMES to ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_enter", "right_ctrl", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_div", "", "print_screen", "right_alt", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "home", "up", "page_up", "", "left", "", "right", "", "end", "down", "page_down", "insert", "delete", "", "", "", "", "", "", "", "left_gui", "right_gui", "menu", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""]
    to pk_list_set(h1_items, h1_index, h1_value)
        set h1_out to []
        set h1_i to 0
        for each h1_item in h1_items
            if h1_i is h1_index then
                set h1_out to push(h1_out, h1_value)
            else
                set h1_out to push(h1_out, h1_item)
            end
            set h1_i to h1_i + 1
        end
        give back h1_out
    end
    to pk_pop(h3_items)
        if length(h3_items) is 0 then
            give back {ok: no, value: "", items: h3_items, reason: "empty"}
        end
        set h3_value to h3_items[0]
        set h3_rest to []
        set h3_i to 1
        while h3_i < length(h3_items)
            set h3_rest to push(h3_rest, h3_items[h3_i])
            set h3_i to h3_i + 1
        end
        give back {ok: yes, value: h3_value, items: h3_rest, reason: "ok"}
    end
    to pk_is_nan(nv_value)
        if is_number(nv_value) is no then
            give back no
        end
        if nv_value is 0 then
            give back no
        end
        if nv_value < 0 then
            give back no
        end
        if nv_value > 0 then
            give back no
        end
        give back yes
    end
    to pk_is_byte(h5b_value)
        if is_number(h5b_value) is no then
            give back no
        end
        if pk_is_nan(h5b_value) is yes then
            give back no
        end
        if h5b_value < 0 or h5b_value > 255 then
            give back no
        end
        if floor(h5b_value) is not h5b_value then
            give back no
        end
        give back yes
    end
    to pk_clamped_index(ci_value, ci_total)
        set ci_max to 0
        if is_number(ci_total) is yes then
            if pk_is_nan(ci_total) is no then
                if ci_total > 0 and floor(ci_total) is ci_total then
                    set ci_max to ci_total
                    if ci_max > PS2_MASK_CAP then
                        set ci_max to PS2_MASK_CAP
                    end
                end
            end
        end
        set ci_index to ci_value
        if is_number(ci_index) is no then
            give back 0
        end
        if pk_is_nan(ci_index) is yes then
            give back 0
        end
        if floor(ci_index) is not ci_index then
            give back 0
        end
        if ci_index < 0 then
            give back 0
        end
        if ci_index > ci_max then
            give back ci_max
        end
        give back ci_index
    end
    to pk_ensure_list(el_value)
        if is_list(el_value) is yes then
            give back el_value
        end
        give back []
    end
    to pk_ensure_text(et_value)
        if is_text(et_value) is yes then
            give back et_value
        end
        give back ""
    end
    to pk_is_count(ic_value)
        if is_number(ic_value) is no then
            give back no
        end
        if pk_is_nan(ic_value) is yes then
            give back no
        end
        if ic_value < 0 or ic_value > PS2_MASK_CAP then
            give back no
        end
        if floor(ic_value) is not ic_value then
            give back no
        end
        give back yes
    end
    to pk_is_bounded_int(bi_value, bi_max)
        if is_number(bi_value) is no then
            give back no
        end
        if pk_is_nan(bi_value) is yes then
            give back no
        end
        if pk_is_nan(bi_max) is yes then
            give back no
        end
        if bi_value < 0 then
            give back no
        end
        if bi_value > bi_max then
            give back no
        end
        if floor(bi_value) is not bi_value then
            give back no
        end
        give back yes
    end
    to pk_ensure_count(ec_value)
        if pk_is_count(ec_value) is no then
            give back 0
        end
        give back floor(ec_value)
    end
    to pk_text_loss_count(tl_value)
        if is_text(tl_value) is yes then
            if length(tl_value) > 0 then
                give back length(tl_value)
            end
        end
        give back 1
    end
    to pk_buffer_loss_count(bl_value)
        if bl_value is nothing then
            give back 0
        end
        if is_list(bl_value) is yes then
            give back length(bl_value)
        end
        if is_text(bl_value) is yes and length(bl_value) is 0 then
            give back 0
        end
        give back pk_text_loss_count(bl_value)
    end
    to pk_list_loss_count(ll_items, ll_start, ll_end)
        set ll_loss to 0
        if is_list(ll_items) is yes then
            set ll_i to ll_start
            if ll_i < 0 then
                set ll_i to 0
            end
            while ll_i < ll_end and ll_i < length(ll_items)
                set ll_loss to pk_sat_add(ll_loss, pk_text_loss_count(ll_items[ll_i]))
                set ll_i to ll_i + 1
            end
        end
        give back ll_loss
    end
    to pk_sat_add(sa_value, sa_delta)
        set sa_base to 0
        if is_number(sa_value) is yes then
            if pk_is_nan(sa_value) is yes then
                give back PS2_MASK_CAP
            end
            if sa_value > 0 then
                if sa_value > PS2_MASK_CAP then
                    set sa_base to PS2_MASK_CAP
                else
                    set sa_base to floor(sa_value)
                end
            end
        end
        set sa_add to 0
        if is_number(sa_delta) is yes then
            if pk_is_nan(sa_delta) is yes then
                give back PS2_MASK_CAP
            end
            if sa_delta > 0 then
                if sa_delta > PS2_MASK_CAP then
                    set sa_add to PS2_MASK_CAP
                else
                    set sa_add to floor(sa_delta)
                end
            end
        end
        if sa_add > PS2_MASK_CAP - sa_base then
            give back PS2_MASK_CAP
        end
        give back sa_base + sa_add
    end
    to pk_sat_mul(sm_value, sm_factor)
        set sm_left to 0
        if is_number(sm_value) is yes then
            if pk_is_nan(sm_value) is yes then
                give back PS2_MASK_CAP
            end
            if sm_value > 0 then
                if sm_value > PS2_MASK_CAP then
                    set sm_left to PS2_MASK_CAP
                else
                    set sm_left to floor(sm_value)
                end
            end
        end
        set sm_right to 0
        if is_number(sm_factor) is yes then
            if pk_is_nan(sm_factor) is yes then
                give back PS2_MASK_CAP
            end
            if sm_factor > 0 then
                if sm_factor > PS2_MASK_CAP then
                    set sm_right to PS2_MASK_CAP
                else
                    set sm_right to floor(sm_factor)
                end
            end
        end
        if sm_left is 0 then
            give back 0
        end
        if sm_right is 0 then
            give back 0
        end
        if sm_left > floor(PS2_MASK_CAP / sm_right) then
            give back PS2_MASK_CAP
        end
        if sm_left * sm_right > PS2_MASK_CAP then
            give back PS2_MASK_CAP
        end
        give back sm_left * sm_right
    end
    to pk_codepoint_allowed(cp_value)
        if cp_value >= 32 and cp_value <= 126 then
            give back yes
        end
        if cp_value >= 160 and cp_value <= 172 then
            give back yes
        end
        if cp_value >= 174 and cp_value <= 846 then
            give back yes
        end
        if cp_value >= 848 and cp_value <= 879 then
            give back yes
        end
        if cp_value >= 880 and cp_value <= 1327 then
            give back yes
        end
        if cp_value >= 1424 and cp_value <= 1524 then
            give back yes
        end
        if cp_value >= 7680 and cp_value <= 8191 then
            give back yes
        end
        if cp_value >= 8192 and cp_value <= 8202 then
            give back yes
        end
        if cp_value >= 8208 and cp_value <= 8231 then
            give back yes
        end
        if cp_value >= 8240 and cp_value <= 8286 then
            give back yes
        end
        if cp_value >= 8352 and cp_value <= 8383 then
            give back yes
        end
        if cp_value >= 8448 and cp_value <= 8527 then
            give back yes
        end
        if cp_value >= 8592 and cp_value <= 9983 then
            give back yes
        end
        if cp_value >= 9984 and cp_value <= 10175 then
            give back yes
        end
        if cp_value >= 12288 and cp_value <= 12351 then
            give back yes
        end
        if cp_value >= 12352 and cp_value <= 12543 then
            give back yes
        end
        if cp_value >= 13312 and cp_value <= 19903 then
            give back yes
        end
        if cp_value >= 19968 and cp_value <= 40959 then
            give back yes
        end
        if cp_value >= 44032 and cp_value <= 55203 then
            give back yes
        end
        if cp_value >= 63744 and cp_value <= 64255 then
            give back yes
        end
        if cp_value >= 65281 and cp_value <= 65374 then
            give back yes
        end
        if cp_value >= 127744 and cp_value <= 129791 then
            give back yes
        end
        give back no
    end
    to pk_char_has_unsafe_control(cu_char)
        set cu_text to pk_ensure_text(cu_char)
        if cu_text is "" then
            give back no
        end
        set cu_bytes to bytes_from_text(cu_text)
        set cu_len to length(cu_bytes)
        if cu_len is 0 then
            give back no
        end
        set cu_check_i to 0
        while cu_check_i < cu_len
            set cu_check_b to cu_bytes[cu_check_i]
            if is_number(cu_check_b) is no then
                give back yes
            end
            if cu_check_b >= 0 and cu_check_b <= 255 then
                if floor(cu_check_b) is not cu_check_b then
                    give back yes
                end
            else
                give back yes
            end
            set cu_check_i to cu_check_i + 1
        end
        set cu_b0 to floor(cu_bytes[0])
        if cu_b0 < 128 then
            if cu_len is not 1 then
                give back yes
            end
            if cu_b0 is 9 or cu_b0 is 10 then
                give back no
            end
            if pk_codepoint_allowed(cu_b0) is yes then
                give back no
            end
            give back yes
        end
        set cu_cp to -1
        if cu_b0 >= 194 and cu_b0 <= 223 then
            if cu_len is not 2 then
                give back yes
            end
            set cu_b1 to floor(cu_bytes[1])
            if cu_b1 >= 128 and cu_b1 <= 191 then
                set cu_cp to (cu_b0 - 192) * 64 + (cu_b1 - 128)
            end
        else
            if cu_b0 >= 224 and cu_b0 <= 239 then
                if cu_len is not 3 then
                    give back yes
                end
                set cu_b1 to floor(cu_bytes[1])
                set cu_b2 to floor(cu_bytes[2])
                if cu_b1 >= 128 and cu_b1 <= 191 and cu_b2 >= 128 and cu_b2 <= 191 then
                    set cu_cp to (cu_b0 - 224) * 4096 + (cu_b1 - 128) * 64 + (cu_b2 - 128)
                    if cu_cp < 2048 then
                        set cu_cp to -1
                    end
                    if cu_cp >= 55296 and cu_cp <= 57343 then
                        set cu_cp to -1
                    end
                end
            else
                if cu_b0 >= 240 and cu_b0 <= 244 then
                    if cu_len is not 4 then
                        give back yes
                    end
                    set cu_b1 to floor(cu_bytes[1])
                    set cu_b2 to floor(cu_bytes[2])
                    set cu_b3 to floor(cu_bytes[3])
                    if cu_b1 >= 128 and cu_b1 <= 191 and cu_b2 >= 128 and cu_b2 <= 191 and cu_b3 >= 128 and cu_b3 <= 191 then
                        set cu_cp to (cu_b0 - 240) * 262144 + (cu_b1 - 128) * 4096 + (cu_b2 - 128) * 64 + (cu_b3 - 128)
                        if cu_cp < 65536 or cu_cp > 1114111 then
                            set cu_cp to -1
                        end
                    end
                end
            end
        end
        if cu_cp < 0 then
            give back yes
        end
        if pk_codepoint_allowed(cu_cp) is yes then
            give back no
        end
        give back yes
    end
    to pk_text_is_ascii(ta_value)
        set ta_text to pk_ensure_text(ta_value)
        set ta_bytes to bytes_from_text(ta_text)
        if length(ta_bytes) is not length(ta_text) then
            give back no
        end
        set ta_i to 0
        while ta_i < length(ta_bytes)
            set ta_b to ta_bytes[ta_i]
            if is_number(ta_b) is no then
                give back no
            end
            if ta_b >= 0 and ta_b <= 127 then
                if floor(ta_b) is not ta_b then
                    give back no
                end
            else
                give back no
            end
            set ta_i to ta_i + 1
        end
        give back yes
    end
    to pk_text_ascii_safe(as_value)
        set as_text to pk_ensure_text(as_value)
        set as_bytes to bytes_from_text(as_text)
        if length(as_bytes) is not length(as_text) then
            give back no
        end
        set as_i to 0
        while as_i < length(as_bytes)
            set as_b to as_bytes[as_i]
            if is_number(as_b) is no then
                give back no
            end
            if as_b >= 32 and as_b <= 126 then
                if floor(as_b) is not as_b then
                    give back no
                end
            else
                if as_b is not 9 and as_b is not 10 then
                    give back no
                end
            end
            set as_i to as_i + 1
        end
        give back yes
    end
    to pk_text_printable_ascii(pa_value)
        set pa_text to pk_ensure_text(pa_value)
        set pa_bytes to bytes_from_text(pa_text)

        if length(pa_bytes) is not length(pa_text) then
            give back no
        end
        set pa_i to 0
        while pa_i < length(pa_bytes)
            set pa_b to pa_bytes[pa_i]
            if is_number(pa_b) is no then
                give back no
            end
            if pa_b >= 32 and pa_b <= 126 then
                if floor(pa_b) is not pa_b then
                    give back no
                end
            else
                give back no
            end
            set pa_i to pa_i + 1
        end
        give back yes
    end
    to pk_text_has_forbidden_ascii_control(fc_text)
        set fc_clean to replace(pk_ensure_text(fc_text), "\t", "")
        set fc_clean to replace(fc_clean, "\n", "")
        set fc_bytes to bytes_from_text(fc_clean)
        if length(fc_bytes) is 0 then
            give back no
        end
        set fc_sorted to sort(fc_bytes)
        if fc_sorted[0] < 32 then
            give back yes
        end
        if fc_sorted[length(fc_sorted) - 1] > 126 then
            give back yes
        end
        give back no
    end
    to pk_text_has_unsafe_control(hc_value)
        set hc_text to pk_ensure_text(hc_value)
        if hc_text is "" then
            give back no
        end
        set hc_bytes to bytes_from_text(hc_text)
        if length(hc_bytes) is length(hc_text) then
            set hc_b_i to 0
            while hc_b_i < length(hc_bytes)
                set hc_b to hc_bytes[hc_b_i]
                if is_number(hc_b) is no then
                    give back yes
                end
                if hc_b >= 32 and hc_b <= 126 then
                    if floor(hc_b) is not hc_b then
                        give back yes
                    end
                else
                    if hc_b is not 9 and hc_b is not 10 then
                        give back yes
                    end
                    if floor(hc_b) is not hc_b then
                        give back yes
                    end
                end
                set hc_b_i to hc_b_i + 1
            end
            give back no
        end
        set hc_i to 0
        while hc_i < length(hc_text)
            if pk_char_has_unsafe_control(text.slice(hc_text, hc_i, 1)) is yes then
                give back yes
            end
            set hc_i to hc_i + 1
        end
        give back no
    end
    to pk_char_codepoint(cc_char)
        set cc_bytes to bytes_from_text(pk_ensure_text(cc_char))
        set cc_len to length(cc_bytes)
        if cc_len is 0 then
            give back -1
        end
        set cc_check_i to 0
        while cc_check_i < cc_len
            set cc_check_b to cc_bytes[cc_check_i]
            if is_number(cc_check_b) is no then
                give back -1
            end
            if cc_check_b >= 0 and cc_check_b <= 255 then
                if floor(cc_check_b) is not cc_check_b then
                    give back -1
                end
            else
                give back -1
            end
            set cc_bytes to pk_list_set(cc_bytes, cc_check_i, floor(cc_check_b))
            set cc_check_i to cc_check_i + 1
        end
        if cc_len is 1 then
            give back cc_bytes[0]
        end
        set cc_b0 to cc_bytes[0]
        if cc_len is 2 then
            if cc_b0 >= 194 and cc_b0 <= 223 then
                set cc_b1 to cc_bytes[1]
                if cc_b1 >= 128 and cc_b1 <= 191 then
                    give back (cc_b0 - 192) * 64 + (cc_b1 - 128)
                end
            end
            give back -1
        end
        if cc_len is 3 then
            if cc_b0 >= 224 and cc_b0 <= 239 then
                set cc_b1 to cc_bytes[1]
                set cc_b2 to cc_bytes[2]
                if cc_b1 >= 128 and cc_b1 <= 191 and cc_b2 >= 128 and cc_b2 <= 191 then
                    set cc_cp to (cc_b0 - 224) * 4096 + (cc_b1 - 128) * 64 + (cc_b2 - 128)
                    if cc_cp >= 2048 and (cc_cp < 55296 or cc_cp > 57343) then
                        give back cc_cp
                    end
                end
            end
            give back -1
        end
        if cc_len is 4 then
            if cc_b0 >= 240 and cc_b0 <= 244 then
                set cc_b1 to cc_bytes[1]
                set cc_b2 to cc_bytes[2]
                set cc_b3 to cc_bytes[3]
                if cc_b1 >= 128 and cc_b1 <= 191 and cc_b2 >= 128 and cc_b2 <= 191 and cc_b3 >= 128 and cc_b3 <= 191 then
                    set cc_cp to (cc_b0 - 240) * 262144 + (cc_b1 - 128) * 4096 + (cc_b2 - 128) * 64 + (cc_b3 - 128)
                    if cc_cp >= 65536 and cc_cp <= 1114111 then
                        give back cc_cp
                    end
                end
            end
            give back -1
        end
        give back -1
    end
    to pk_ascii_printable_char(ap_code)
        set ap_table to "!\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
        if ap_code < 33 or ap_code > 126 then
            give back ""
        end
        give back text.slice(ap_table, ap_code - 33, 1)
    end
    to pk_text_fold_fullwidth(fw_value)
        set fw_text to pk_ensure_text(fw_value)
        if length(bytes_from_text(fw_text)) is length(fw_text) then
            give back {text: fw_text, changed: no}
        end
        set fw_parts to []
        set fw_changed to no
        set fw_i to 0
        while fw_i < length(fw_text)
            set fw_ch to text.slice(fw_text, fw_i, 1)
            set fw_cp to pk_char_codepoint(fw_ch)
            if fw_cp >= 65281 and fw_cp <= 65374 then
                set fw_parts to push(fw_parts, pk_ascii_printable_char(fw_cp - 65248))
                set fw_changed to yes
            else
                if fw_cp is 12288 then
                    set fw_parts to push(fw_parts, " ")
                    set fw_changed to yes
                else
                    set fw_parts to push(fw_parts, fw_ch)
                end
            end
            set fw_i to fw_i + 1
        end
        if fw_changed is no then
            give back {text: fw_text, changed: no}
        end
        give back {text: join(fw_parts, ""), changed: fw_changed}
    end
    to pk_cap_text_bytes(tb_value, tb_cap)
        set tb_text to pk_ensure_text(tb_value)
        set tb_limit to pk_ensure_count(tb_cap)
        if tb_limit <= 0 then
            give back ""
        end
        set tb_total to length(tb_text)
        set tb_work to tb_text
        if tb_total > tb_limit then
            set tb_work to text.slice(tb_text, 0, tb_limit)
        end
        if length(bytes_from_text(tb_work)) <= tb_limit then
            if tb_total <= tb_limit then
                give back tb_text
            end
            give back tb_work
        end
        set tb_used to 0
        set tb_keep to 0
        set tb_i to 0
        while tb_i < length(tb_work)
            set tb_char to text.slice(tb_work, tb_i, 1)
            set tb_len to length(bytes_from_text(tb_char))
            if tb_len < 1 then
                set tb_len to 1
            end
            if tb_used + tb_len > tb_limit then
                give back text.slice(tb_work, 0, tb_keep)
            end
            set tb_used to tb_used + tb_len
            set tb_keep to tb_keep + 1
            set tb_i to tb_i + 1
        end
        give back tb_work
    end
    to pk_text_within_bytes(tw_value, tw_cap)
        set tw_text to pk_ensure_text(tw_value)
        set tw_limit to pk_ensure_count(tw_cap)
        if length(tw_text) > tw_limit then
            give back no
        end
        if length(bytes_from_text(tw_text)) > tw_limit then
            give back no
        end
        give back yes
    end
    to pk_cap_text(ct_value, ct_cap)
        give back pk_cap_text_bytes(ct_value, ct_cap)
    end
    to pk_queue_text_normalize(qn_value, qn_cap)
        set qn_limit to pk_ensure_count(qn_cap)
        set qn_raw to pk_ensure_text(qn_value)
        if qn_limit <= 0 then
            set qn_fail_dropped to 0
            if length(qn_raw) > 0 then
                set qn_fail_dropped to length(qn_raw)
                if qn_fail_dropped > PS2_MASK_CAP then
                    set qn_fail_dropped to PS2_MASK_CAP
                end
            end
            set qn_fail_damaged to no
            if qn_fail_dropped > 0 then
                set qn_fail_damaged to yes
            end
            give back {segments: [""], dropped: qn_fail_dropped, truncated: qn_fail_damaged, normalized: no}
        end
        set qn_pre_cap to 0
        if qn_limit > floor(PS2_MASK_CAP / 4) then
            set qn_pre_cap to PS2_MASK_CAP
        else
            set qn_pre_cap to qn_limit * 4
        end
        set qn_dropped to 0
        if pk_text_within_bytes(qn_raw, qn_pre_cap) is no then
            set qn_pre_before to length(qn_raw)
            set qn_raw to pk_cap_text_bytes(qn_raw, qn_pre_cap)
            set qn_pre_drop to qn_pre_before - length(qn_raw)
            if qn_pre_drop < 1 then
                set qn_pre_drop to 1
            end
            set qn_dropped to pk_sat_add(qn_dropped, qn_pre_drop)
        end
        set qn_fold to pk_text_fold_fullwidth(qn_raw)
        set qn_text to qn_fold.text
        set qn_normalized to qn_fold.changed
        if pk_text_within_bytes(qn_text, qn_limit) is no then
            set qn_before_chars to length(qn_text)
            set qn_text to pk_cap_text_bytes(qn_text, qn_limit)
            set qn_post_drop to qn_before_chars - length(qn_text)
            if qn_post_drop < 1 then
                set qn_post_drop to 1
            end
            set qn_dropped to pk_sat_add(qn_dropped, qn_post_drop)
        end
        set qn_segments to []
        set qn_current to ""
        set qn_i to 0
        while qn_i < length(qn_text)
            set qn_ch to text.slice(qn_text, qn_i, 1)
            if qn_ch is "\n" then
                if qn_current is not "" then
                    set qn_segments to push(qn_segments, qn_current)
                end
                set qn_segments to push(qn_segments, "\n")
                set qn_current to ""
            else
                set qn_keep to yes
                if qn_ch is not "\t" then
                    if pk_char_has_unsafe_control(qn_ch) is yes then
                        set qn_keep to no
                    end
                end
                if qn_keep is yes then
                    set qn_current to qn_current + qn_ch
                else
                    set qn_dropped to pk_sat_add(qn_dropped, 1)
                end
            end
            set qn_i to qn_i + 1
        end
        if qn_current is not "" then
            set qn_segments to push(qn_segments, qn_current)
        end
        if length(qn_segments) is 0 then
            set qn_segments to [""]
        end
        set qn_damaged to no
        if qn_dropped > 0 then
            set qn_damaged to yes
        end
        give back {segments: qn_segments, dropped: qn_dropped, truncated: qn_damaged, normalized: qn_normalized}
    end
    to pk_queue_entry_clean(qe_entry)
        if is_text(qe_entry) is no then
            give back no
        end
        if qe_entry is "" then
            give back yes
        end
        if qe_entry is "\n" then
            give back yes
        end
        if length(qe_entry) > PS2_QUEUE_ENTRY_CAP then
            give back no
        end
        set qe_bytes to bytes_from_text(qe_entry)
        if length(qe_bytes) > PS2_QUEUE_ENTRY_CAP then
            give back no
        end
        if length(qe_bytes) is length(qe_entry) then
            set qe_b_i to 0
            while qe_b_i < length(qe_bytes)
                set qe_b to qe_bytes[qe_b_i]
                if is_number(qe_b) is no then
                    give back no
                end
                if pk_is_nan(qe_b) is yes then
                    give back no
                end
                if floor(qe_b) is not qe_b then
                    give back no
                end
                if qe_b < 0 or qe_b > 255 then
                    give back no
                end
                set qe_b to floor(qe_b)
                if qe_b is 10 then
                    give back no
                end
                if qe_b is not 9 then
                    if qe_b < 32 or qe_b is 127 then
                        give back no
                    end
                end
                set qe_b_i to qe_b_i + 1
            end
            give back yes
        end
        set qe_fold to pk_text_fold_fullwidth(qe_entry)
        if qe_fold.changed is yes then
            give back no
        end
        if contains(qe_entry, "\n") is yes then
            give back no
        end
        if pk_text_has_unsafe_control(qe_entry) is yes then
            give back no
        end
        give back yes
    end
    to pk_is_bool(ib_value)
        if ib_value is yes then
            give back yes
        end
        if ib_value is no then
            give back yes
        end
        give back no
    end
    to pk_normalize_flag(nf_value)
        if pk_is_bool(nf_value) is no then
            give back yes
        end
        if nf_value is yes then
            give back yes
        end
        give back no
    end
    to pk_fail_closed_flag(fc_value)
        if pk_is_bool(fc_value) is no then
            give back yes
        end
        if fc_value is yes then
            give back yes
        end
        give back no
    end
    to pk_normalize_flags(nfs_flags)
        set nfs_out to []
        if is_list(nfs_flags) is no then
            give back nfs_out
        end
        set nfs_i to 0
        while nfs_i < length(nfs_flags) and nfs_i < PS2_SCAN_CAP
            set nfs_out to push(nfs_out, pk_normalize_flag(nfs_flags[nfs_i]))
            set nfs_i to nfs_i + 1
        end
        give back nfs_out
    end
    to pk_response_flags_sane(rf_flags)
        set rf_out to []
        if is_list(rf_flags) is no then
            give back rf_out
        end
        set rf_i to 0
        while rf_i < length(rf_flags) and rf_i < PS2_SCAN_CAP
            set rf_out to push(rf_out, pk_fail_closed_flag(rf_flags[rf_i]))
            set rf_i to rf_i + 1
        end
        give back rf_out
    end

    to pk_scrub_text(tx_value, tx_cap)
        set tx_limit to pk_ensure_count(tx_cap)
        set tx_raw to pk_ensure_text(tx_value)
        if tx_limit <= 0 then
            set tx_fail_dropped to 0
            if length(tx_raw) > 0 then
                set tx_fail_dropped to length(tx_raw)
                if tx_fail_dropped > PS2_MASK_CAP then
                    set tx_fail_dropped to PS2_MASK_CAP
                end
            end
            give back {text: "", dropped: tx_fail_dropped}
        end
        set tx_pre_cap to 0
        if tx_limit > floor(PS2_MASK_CAP / 4) then
            set tx_pre_cap to PS2_MASK_CAP
        else
            set tx_pre_cap to tx_limit * 4
        end
        set tx_dropped to 0
        if length(tx_raw) > tx_pre_cap then
            set tx_pre_before to length(tx_raw)
            set tx_raw to pk_cap_text_bytes(tx_raw, tx_pre_cap)
            set tx_dropped to tx_pre_before - length(tx_raw)
            if tx_dropped < 1 then
                set tx_dropped to 1
            end
        end
        set tx_fold to pk_text_fold_fullwidth(tx_raw)
        set tx_text to tx_fold.text
        if pk_text_within_bytes(tx_text, tx_limit) is no then
            set tx_before_chars to length(tx_text)
            set tx_text to pk_cap_text_bytes(tx_text, tx_limit)
            set tx_post_drop to tx_before_chars - length(tx_text)
            if tx_post_drop < 1 then
                set tx_post_drop to 1
            end
            set tx_dropped to tx_dropped + tx_post_drop
        end
        set tx_len to length(tx_text)
        if pk_text_ascii_safe(tx_text) is yes then
            give back {text: tx_text, dropped: tx_dropped}
        end
        set tx_pieces to []
        set tx_start to 0
        set tx_i to 0
        while tx_i < tx_len
            set tx_ch to text.slice(tx_text, tx_i, 1)
            set tx_keep to yes
            if tx_ch is not "\n" and tx_ch is not "\t" then
                if pk_char_has_unsafe_control(tx_ch) is yes then
                    set tx_keep to no
                end
            end
            if tx_keep is no then
                set tx_dropped to tx_dropped + 1
                if tx_i > tx_start then
                    set tx_pieces to push(tx_pieces, text.slice(tx_text, tx_start, tx_i - tx_start))
                end
                set tx_start to tx_i + 1
            end
            set tx_i to tx_i + 1
        end
        if tx_start is 0 then
            give back {text: tx_text, dropped: tx_dropped}
        end
        if tx_start < tx_len then
            set tx_pieces to push(tx_pieces, text.slice(tx_text, tx_start, tx_len - tx_start))
        end
        give back {text: join(tx_pieces, ""), dropped: tx_dropped}
    end
    to pk_typed_ascii_clean(tc_text)
        if is_text(tc_text) is no then
            give back no
        end
        give back pk_text_ascii_safe(tc_text)
    end
    to pk_typed_fast_ok(tf_keyboard)
        if is_text(tf_keyboard.typed) is no then
            give back no
        end
        set tf_text to tf_keyboard.typed
        if length(tf_text) > PS2_TYPED_CAP then
            give back no
        end
        set tf_chars to length(tf_text)
        set tf_bytes to length(bytes_from_text(tf_text))
        if tf_bytes is not tf_chars then
            give back no
        end
        if pk_text_has_forbidden_ascii_control(tf_text) is yes then
            give back no
        end
        if tf_bytes > PS2_TYPED_CAP then
            give back no
        end
        if is_text(tf_keyboard.typed_verified) is no or tf_keyboard.typed_verified is not tf_text then
            give back no
        end
        if pk_is_bounded_int(tf_keyboard.typed_chars, PS2_MASK_CAP) is no then
            give back no
        end
        if floor(tf_keyboard.typed_chars) is not tf_chars then
            give back no
        end
        if pk_is_bounded_int(tf_keyboard.typed_bytes, PS2_MASK_CAP) is no then
            give back no
        end
        if floor(tf_keyboard.typed_bytes) is not tf_bytes then
            give back no
        end
        if pk_is_bounded_int(tf_keyboard.typed_verified_bytes, PS2_MASK_CAP) is no then
            give back no
        end
        if floor(tf_keyboard.typed_verified_bytes) is not tf_bytes then
            give back no
        end
        if tf_keyboard.typed_ascii is not yes then
            give back no
        end
        if tf_keyboard.typed_verified_ascii is not yes then
            give back no
        end
        give back yes
    end
    to pk_typed_sane(tk_keyboard)
        if pk_typed_fast_ok(tk_keyboard) is yes then
            give back tk_keyboard
        end
        set tk_text to pk_ensure_text(tk_keyboard.typed)
        set tk_loss to 0
        if length(tk_text) > PS2_TYPED_CAP then
            set tk_loss to length(tk_text) - PS2_TYPED_CAP
            set tk_text to text.slice(tk_text, 0, PS2_TYPED_CAP)
        end
        set tk_pre_bytes to length(bytes_from_text(tk_text))
        if tk_pre_bytes > PS2_TYPED_CAP then
            set tk_capped to pk_cap_text_bytes(tk_text, PS2_TYPED_CAP)
            set tk_byte_loss to length(tk_text) - length(tk_capped)
            if tk_byte_loss < 1 then
                set tk_byte_loss to 1
            end
            set tk_loss to tk_loss + tk_byte_loss
            set tk_text to tk_capped
        end
        set tk_scrub to pk_scrub_text(tk_text, PS2_TYPED_CAP)
        set tk_loss to tk_loss + tk_scrub.dropped
        set tk_text to tk_scrub.text
        set tk_post_bytes to length(bytes_from_text(tk_text))
        if tk_post_bytes > PS2_TYPED_CAP then
            set tk_capped2 to pk_cap_text_bytes(tk_text, PS2_TYPED_CAP)
            set tk_byte_loss2 to length(tk_text) - length(tk_capped2)
            if tk_byte_loss2 < 1 then
                set tk_byte_loss2 to 1
            end
            set tk_loss to tk_loss + tk_byte_loss2
            set tk_text to tk_capped2
        end
        if tk_loss > 0 then
            set tk_keyboard.dropped to pk_sat_add(tk_keyboard.dropped, tk_loss)
        end
        set tk_chars to length(tk_text)
        set tk_bytes to length(bytes_from_text(tk_text))
        set tk_ascii to no
        if tk_bytes is tk_chars then
            set tk_ascii to yes
        end
        set tk_keyboard.typed to tk_text
        set tk_keyboard.typed_chars to tk_chars
        set tk_keyboard.typed_bytes to tk_bytes
        set tk_keyboard.typed_ascii to tk_ascii
        set tk_keyboard.typed_verified to tk_text
        set tk_keyboard.typed_verified_bytes to tk_bytes
        set tk_keyboard.typed_verified_ascii to tk_ascii
        give back tk_keyboard
    end
    to pk_byte_list(bl_value)
        if is_list(bl_value) is no then
            give back {ok: no, items: []}
        end
        if length(bl_value) > PS2_PAUSE_CAP then
            give back {ok: no, items: []}
        end
        set bl_items to []
        set bl_i to 0
        while bl_i < length(bl_value)
            if pk_is_byte(bl_value[bl_i]) is no then
                give back {ok: no, items: []}
            end
            set bl_items to push(bl_items, bl_value[bl_i])
            set bl_i to bl_i + 1
        end
        give back {ok: yes, items: bl_items}
    end
    to pk_pause_sequence(ps_set)
        if ps_set is 1 then
            give back [29, 69, 225, 157, 197]
        end
        if ps_set is 2 then
            give back [20, 119, 225, 240, 20, 240, 119]
        end
        give back []
    end
    to pk_pause_sane(ps_keyboard)
        set ps_fast to yes
        if ps_keyboard.pause_remaining is not 0 then
            set ps_fast to no
        end
        if is_list(ps_keyboard.pause_expected) is no then
            set ps_fast to no
        else
            if length(ps_keyboard.pause_expected) is not 0 then
                set ps_fast to no
            end
        end
        if is_list(ps_keyboard.pause_buffer) is no then
            set ps_fast to no
        else
            if length(ps_keyboard.pause_buffer) is not 0 then
                set ps_fast to no
            end
        end
        if is_list(ps_keyboard.pause_seq) is no then
            set ps_fast to no
        else
            if length(ps_keyboard.pause_seq) is not 0 then
                set ps_fast to no
            end
        end
        if ps_fast is yes then
            give back ps_keyboard
        end
        set ps_remaining to pk_ensure_count(ps_keyboard.pause_remaining)
        set ps_expected_result to pk_byte_list(ps_keyboard.pause_expected)
        set ps_buffer_result to pk_byte_list(ps_keyboard.pause_buffer)
        set ps_seq_result to pk_byte_list(ps_keyboard.pause_seq)
        set ps_expected to ps_expected_result.items
        set ps_buffer to ps_buffer_result.items
        set ps_seq to ps_seq_result.items
        set ps_valid to yes
        if ps_remaining > PS2_PAUSE_CAP then
            set ps_valid to no
        end
        if ps_expected_result.ok is no or ps_buffer_result.ok is no then
            set ps_valid to no
        end
        if ps_remaining is 0 then
            set ps_expected to []
            set ps_buffer to []
            set ps_seq to []
        else
            set ps_canonical to pk_pause_sequence(ps_keyboard.scancode_set)
            if ps_remaining is not length(ps_expected) then
                set ps_valid to no
            end
            if length(ps_buffer) + ps_remaining > PS2_PAUSE_CAP then
                set ps_valid to no
            end
            if length(ps_buffer) + ps_remaining is not length(ps_canonical) then
                set ps_valid to no
            end
            if ps_seq_result.ok is no then
                set ps_valid to no
            end
            if length(ps_seq) > 0 and ps_seq is not ps_canonical then
                set ps_valid to no
            end
            set ps_i to 0
            while ps_i < length(ps_buffer) and ps_i < length(ps_canonical)
                if ps_buffer[ps_i] is not ps_canonical[ps_i] then
                    set ps_valid to no
                end
                set ps_i to ps_i + 1
            end
            set ps_j to 0
            while ps_j < length(ps_expected) and length(ps_buffer) + ps_j < length(ps_canonical)
                if ps_expected[ps_j] is not ps_canonical[length(ps_buffer) + ps_j] then
                    set ps_valid to no
                end
                set ps_j to ps_j + 1
            end
        end
        if ps_valid is no then
            set ps_remaining to 0
            set ps_expected to []
            set ps_buffer to []
            set ps_seq to []
        end
        set ps_keyboard.pause_remaining to ps_remaining
        set ps_keyboard.pause_expected to ps_expected
        set ps_keyboard.pause_buffer to ps_buffer
        set ps_keyboard.pause_seq to ps_seq
        give back ps_keyboard
    end
    to pk_queue_pending(h3q_keyboard)
        set h3q_queue to pk_ensure_list(h3q_keyboard.queue)
        set h3q_keyboard.queue to h3q_queue
        set h3q_total to length(h3q_queue)
        set h3q_index to pk_clamped_index(h3q_keyboard.queue_index, h3q_total)
        give back h3q_total - h3q_index
    end
    to pk_queue_drop_head(dh_keyboard, dh_count)
        set dh_queue to pk_ensure_list(dh_keyboard.queue)
        set dh_total to length(dh_queue)
        set dh_drop to pk_ensure_count(dh_count)
        if dh_drop <= 0 then
            set dh_keyboard.queue to dh_queue
            set dh_keyboard.queue_index to pk_clamped_index(dh_keyboard.queue_index, dh_total)
            give back dh_keyboard
        end
        if dh_drop > dh_total then
            set dh_drop to dh_total
        end
        set dh_cursor to pk_clamped_index(dh_keyboard.queue_index, dh_total)
        set dh_new to pk_tail_list(dh_queue, dh_drop)
        set dh_new_cursor to 0
        if dh_cursor > dh_drop then
            set dh_new_cursor to dh_cursor - dh_drop
        end
        set dh_keyboard.queue to dh_new
        set dh_keyboard.queue_index to pk_clamped_index(dh_new_cursor, length(dh_new))
        give back dh_keyboard
    end
    to pk_queue_compact(h3c_keyboard)
        set h3c_queue to pk_ensure_list(h3c_keyboard.queue)
        set h3c_keyboard.queue to h3c_queue
        set h3c_total to length(h3c_queue)
        set h3c_index to pk_clamped_index(h3c_keyboard.queue_index, h3c_total)
        if h3c_index <= 0 then
            set h3c_keyboard.queue_index to 0
            give back h3c_keyboard
        end
        set h3c_rest to []
        set h3c_i to h3c_index
        while h3c_i < h3c_total
            set h3c_rest to push(h3c_rest, h3c_queue[h3c_i])
            set h3c_i to h3c_i + 1
        end
        set h3c_keyboard.queue to h3c_rest
        set h3c_keyboard.queue_index to 0
        give back h3c_keyboard
    end
    to pk_queue_sanitize_entry(qs_keyboard, qs_index)
        set qs_queue to pk_ensure_list(qs_keyboard.queue)
        set qs_keyboard.queue to qs_queue
        if pk_is_count(qs_index) is no then
            give back qs_keyboard
        end
        set qs_index to floor(qs_index)
        if qs_index >= length(qs_queue) then
            give back qs_keyboard
        end
        set qs_entry to qs_queue[qs_index]
        if pk_queue_entry_clean(qs_entry) is yes then
            give back qs_keyboard
        end
        if is_text(qs_entry) is no then
            set qs_keyboard.queue to pk_list_set(qs_queue, qs_index, "")
            set qs_keyboard.dropped to pk_sat_add(qs_keyboard.dropped, 1)
            give back qs_keyboard
        end
        set qs_norm to pk_queue_text_normalize(qs_entry, PS2_QUEUE_ENTRY_CAP)
        if qs_norm.dropped > 0 then
            set qs_keyboard.dropped to pk_sat_add(qs_keyboard.dropped, qs_norm.dropped)
        end
        set qs_parts to qs_norm.segments
        if length(qs_parts) <= 1 then
            if length(qs_parts) is 1 then
                if qs_queue[qs_index] is not qs_parts[0] then
                    set qs_keyboard.queue to pk_list_set(qs_queue, qs_index, qs_parts[0])
                end
            end
            give back qs_keyboard
        end
        set qs_out to []
        set qs_i to 0
        while qs_i < length(qs_queue)
            if qs_i is qs_index then
                set qs_j to 0
                while qs_j < length(qs_parts)
                    if length(qs_out) < PS2_QUEUE_CAP then
                        set qs_out to push(qs_out, qs_parts[qs_j])
                    else
                        set qs_keyboard.dropped to pk_sat_add(qs_keyboard.dropped, pk_text_loss_count(qs_parts[qs_j]))
                    end
                    set qs_j to qs_j + 1
                end
            else
                if length(qs_out) < PS2_QUEUE_CAP then
                    set qs_out to push(qs_out, qs_queue[qs_i])
                else
                    set qs_keyboard.dropped to pk_sat_add(qs_keyboard.dropped, pk_text_loss_count(qs_queue[qs_i]))
                end
            end
            set qs_i to qs_i + 1
        end
        set qs_keyboard.queue to qs_out
        set qs_cursor to qs_keyboard.queue_index
        if pk_is_count(qs_cursor) is yes and qs_cursor > qs_index then
            set qs_cursor to qs_cursor + length(qs_parts) - 1
        end
        set qs_keyboard.queue_index to pk_clamped_index(qs_cursor, length(qs_out))
        give back qs_keyboard
    end
    to pk_valid_bit_index(vi_index)
        if is_number(vi_index) is no then
            give back no
        end
        if pk_is_nan(vi_index) is yes then
            give back no
        end
        if vi_index < 0 or vi_index > PS2_BIT_INDEX_MAX then
            give back no
        end
        if floor(vi_index) is not vi_index then
            give back no
        end
        give back yes
    end
    to pk_valid_mask(vm_mask)
        if is_number(vm_mask) is no then
            give back no
        end
        if pk_is_nan(vm_mask) is yes then
            give back no
        end
        if vm_mask < 0 or vm_mask > PS2_MASK_CAP then
            give back no
        end
        if floor(vm_mask) is not vm_mask then
            give back no
        end
        give back yes
    end

    to pk_head_list(hl_items, hl_cap)
        set hl_out to []
        set hl_i to 0
        while hl_i < length(hl_items) and hl_i < hl_cap
            set hl_out to push(hl_out, hl_items[hl_i])
            set hl_i to hl_i + 1
        end
        give back hl_out
    end
    to pk_tail_list(tl_items, tl_start)
        set tl_out to []
        set tl_i to pk_clamped_index(tl_start, length(tl_items))
        while tl_i < length(tl_items)
            set tl_out to push(tl_out, tl_items[tl_i])
            set tl_i to tl_i + 1
        end
        give back tl_out
    end
    to pk_requeue_list(rq_pending, rq_index, rq_replay)
        set rq_out to []
        set rq_i to 0
        while rq_i < length(rq_replay) and length(rq_out) < PS2_REPLAY_BUF_CAP
            set rq_out to push(rq_out, rq_replay[rq_i])
            set rq_i to rq_i + 1
        end
        set rq_j to pk_clamped_index(rq_index, length(rq_pending))
        while rq_j < length(rq_pending) and length(rq_out) < PS2_REPLAY_BUF_CAP
            set rq_out to push(rq_out, rq_pending[rq_j])
            set rq_j to rq_j + 1
        end
        give back rq_out
    end
    to pk_byte_wrap(bw_value)
        if is_number(bw_value) is no then
            give back bw_value
        end
        if pk_is_nan(bw_value) is yes then
            give back bw_value
        end
        if bw_value < 0 - PS2_MASK_CAP or bw_value > PS2_MASK_CAP then
            give back bw_value
        end
        if floor(bw_value) is not bw_value then
            give back bw_value
        end
        set bw_int to floor(bw_value)
        set bw_mod to bw_int % 256
        if bw_mod < 0 then
            set bw_mod to bw_mod + 256
        end
        give back bw_mod
    end
    to pk_set_bit(h4_mask, h4_index, h4_on)
        if pk_valid_mask(h4_mask) is no then
            give back h4_mask
        end
        if pk_valid_bit_index(h4_index) is no then
            give back h4_mask
        end
        if h4_on is not 0 and h4_on is not 1 then
            give back h4_mask
        end
        set h4_place to 1
        repeat h4_index times
            set h4_place to h4_place * 2
        end
        if h4_place > PS2_MASK_CAP then
            give back h4_mask
        end
        set h4_bit to floor(floor(h4_mask) / h4_place) % 2
        if h4_on is 1 then
            if h4_bit is 0 then
                if h4_mask + h4_place > PS2_MASK_CAP then
                    give back h4_mask
                end
                give back h4_mask + h4_place
            end
        else
            if h4_bit is 1 then
                give back h4_mask - h4_place
            end
        end
        give back h4_mask
    end
    to pk_bit_value(h5_mask, h5_index)
        if pk_valid_mask(h5_mask) is no then
            give back 0
        end
        if pk_valid_bit_index(h5_index) is no then
            give back 0
        end
        set h5_place to 1
        repeat h5_index times
            set h5_place to h5_place * 2
        end
        if h5_place > PS2_MASK_CAP then
            give back 0
        end
        give back floor(floor(h5_mask) / h5_place) % 2
    end
    to pk_is_letter_name(h6_name)
        if is_text(h6_name) is no then
            give back no
        end
        set h6_bytes to bytes_from_text(h6_name)
        if length(h6_bytes) is not 1 then
            give back no
        end
        set h6_b to h6_bytes[0]
        if is_number(h6_b) is no then
            give back no
        end
        if pk_is_nan(h6_b) is yes then
            give back no
        end
        if floor(h6_b) is not h6_b then
            give back no
        end
        if h6_b >= 97 and h6_b <= 122 then
            give back yes
        end
        give back no
    end
    to pk_base_char(h7_name)
        if h7_name is "space" then
            give back " "
        end
        if h7_name is "enter" then
            give back "\n"
        end
        if h7_name is "tab" then
            give back "\t"
        end
        if h7_name is "keypad_enter" then
            give back "\n"
        end
        if h7_name is "keypad_0" then
            give back "0"
        end
        if h7_name is "keypad_1" then
            give back "1"
        end
        if h7_name is "keypad_2" then
            give back "2"
        end
        if h7_name is "keypad_3" then
            give back "3"
        end
        if h7_name is "keypad_4" then
            give back "4"
        end
        if h7_name is "keypad_5" then
            give back "5"
        end
        if h7_name is "keypad_6" then
            give back "6"
        end
        if h7_name is "keypad_7" then
            give back "7"
        end
        if h7_name is "keypad_8" then
            give back "8"
        end
        if h7_name is "keypad_9" then
            give back "9"
        end
        if h7_name is "keypad_decimal" then
            give back "."
        end
        if h7_name is "keypad_add" then
            give back "+"
        end
        if h7_name is "keypad_sub" then
            give back "-"
        end
        if h7_name is "keypad_mul" then
            give back "*"
        end
        if h7_name is "keypad_div" then
            give back "/"
        end
        if is_text(h7_name) is yes then
            set h7_bytes to bytes_from_text(h7_name)
            if length(h7_bytes) is 1 then
                set h7_b to h7_bytes[0]
                if is_number(h7_b) is yes then
                    if pk_is_nan(h7_b) is no then
                        if floor(h7_b) is h7_b then
                            if h7_b >= 32 and h7_b <= 126 then
                                give back h7_name
                            end
                        end
                    end
                end
            end
        end
        give back ""
    end
    to pk_shift_char(h8_name)
        if pk_is_letter_name(h8_name) is yes then
            give back uppercase(h8_name)
        end
        if h8_name is "1" then
            give back "!"
        end
        if h8_name is "2" then
            give back "@"
        end
        if h8_name is "3" then
            give back "#"
        end
        if h8_name is "4" then
            give back "$"
        end
        if h8_name is "5" then
            give back "%"
        end
        if h8_name is "6" then
            give back "^"
        end
        if h8_name is "7" then
            give back "&"
        end
        if h8_name is "8" then
            give back "*"
        end
        if h8_name is "9" then
            give back "("
        end
        if h8_name is "0" then
            give back ")"
        end
        if h8_name is "`" then
            give back "~"
        end
        if h8_name is "-" then
            give back "_"
        end
        if h8_name is "=" then
            give back "+"
        end
        if h8_name is "[" then
            give back "{"
        end
        if h8_name is "]" then
            give back "}"
        end
        if h8_name is "\\" then
            give back "|"
        end
        if h8_name is ";" then
            give back ":"
        end
        if h8_name is "'" then
            give back "\""
        end
        if h8_name is "," then
            give back "<"
        end
        if h8_name is "." then
            give back ">"
        end
        if h8_name is "/" then
            give back "?"
        end
        if h8_name is "space" then
            give back " "
        end
        if h8_name is "enter" then
            give back "\n"
        end
        if h8_name is "tab" then
            give back "\t"
        end
        if h8_name is "keypad_enter" then
            give back "\n"
        end
        give back ""
    end
    to pk_set2_names()
        give back PK_SET2_NAMES
    end
    to pk_set1_keypad_names()
        give back PK_SET1_KEYPAD_NAMES
    end
    to pk_set2_ext_names()
        give back PK_SET2_EXT_NAMES
    end
    to pk_set1_names()
        give back PK_SET1_NAMES
    end
    to pk_set1_ext_names()
        give back PK_SET1_EXT_NAMES
    end
    to controller_new()
        give back {kind: "i8042", config: 0, out: [], out_index: 0, response_flags: [], pending: "", command_count: 0, data_writes: 0, commands: 0, reads: 0, writes: 0, irqs: 0, dropped: 0, acks: 0, irq_level: 0, overrun: no, bat_pending: no, irq_enabled: no, keyboard_enabled: yes, aux_enabled: no, self_test_ok: no, last_command: 0, last_was_command: no, inbuf: 0, self_test_seq: 0, self_test_token: 0, bad_state: no, resyncs: 0}
    end
    to new_controller()
        give back controller_new()
    end
    to ps2_new()
        give back controller_new()
    end
    to pk_is_controller(pc_value)
        if pc_value is nothing then
            give back no
        end
        if is_list(pc_value) is yes then
            give back no
        end
        if is_text(pc_value) is yes then
            give back no
        end
        if is_number(pc_value) is yes then
            give back no
        end
        if pc_value is yes then
            give back no
        end
        if pc_value is no then
            give back no
        end
        if pc_value.kind is not "i8042" then
            give back no
        end
        if is_list(pc_value.out) is no then
            give back no
        end
        if is_list(pc_value.response_flags) is no then
            give back no
        end
        if is_text(pc_value.pending) is no then
            give back no
        end
        if pk_is_count(pc_value.config) is no then
            give back no
        end
        if pk_is_count(pc_value.out_index) is no then
            give back no
        end
        if pk_is_count(pc_value.command_count) is no then
            give back no
        end
        if pk_is_count(pc_value.data_writes) is no then
            give back no
        end
        if pk_is_count(pc_value.commands) is no then
            give back no
        end
        if pk_is_count(pc_value.reads) is no then
            give back no
        end
        if pk_is_count(pc_value.writes) is no then
            give back no
        end
        if pk_is_count(pc_value.irqs) is no then
            give back no
        end
        if pk_is_count(pc_value.dropped) is no then
            give back no
        end
        if pk_is_count(pc_value.acks) is no then
            give back no
        end
        if pk_is_count(pc_value.irq_level) is no then
            give back no
        end
        if pk_is_count(pc_value.last_command) is no then
            give back no
        end
        if pk_is_bool(pc_value.overrun) is no then
            give back no
        end
        if pk_is_bool(pc_value.bat_pending) is no then
            give back no
        end
        if pk_is_bool(pc_value.irq_enabled) is no then
            give back no
        end
        if pk_is_bool(pc_value.keyboard_enabled) is no then
            give back no
        end
        if pk_is_bool(pc_value.aux_enabled) is no then
            give back no
        end
        if pk_is_bool(pc_value.self_test_ok) is no then
            give back no
        end
        if pk_is_bool(pc_value.last_was_command) is no then
            give back no
        end
        give back yes
    end
    to pk_controller_fast_ok(fc_ctrl)
        if fc_ctrl is nothing then
            give back no
        end
        if is_list(fc_ctrl) is yes then
            give back no
        end
        if is_text(fc_ctrl) is yes then
            give back no
        end
        if is_number(fc_ctrl) is yes then
            give back no
        end
        if fc_ctrl is yes or fc_ctrl is no then
            give back no
        end
        if fc_ctrl.kind is not "i8042" then
            give back no
        end
        if is_list(fc_ctrl.out) is no or is_list(fc_ctrl.response_flags) is no then
            give back no
        end
        if is_text(fc_ctrl.pending) is no then
            give back no
        end
        if fc_ctrl.bad_state is not no then
            give back no
        end
        if fc_ctrl.overrun is not yes and fc_ctrl.overrun is not no then
            give back no
        end
        if fc_ctrl.bat_pending is not yes and fc_ctrl.bat_pending is not no then
            give back no
        end
        if fc_ctrl.irq_enabled is not yes and fc_ctrl.irq_enabled is not no then
            give back no
        end
        if fc_ctrl.keyboard_enabled is not yes and fc_ctrl.keyboard_enabled is not no then
            give back no
        end
        if fc_ctrl.aux_enabled is not yes and fc_ctrl.aux_enabled is not no then
            give back no
        end
        set fc_aux_bit to no
        if pk_bit_value(fc_ctrl.config, 1) is 1 and pk_bit_value(fc_ctrl.config, 2) is 0 then
            set fc_aux_bit to yes
        end
        if fc_aux_bit is yes and fc_ctrl.aux_enabled is no then
            give back no
        end
        if fc_aux_bit is no and fc_ctrl.aux_enabled is yes then
            give back no
        end
        if fc_ctrl.self_test_ok is not yes and fc_ctrl.self_test_ok is not no then
            give back no
        end
        if fc_ctrl.last_was_command is not yes and fc_ctrl.last_was_command is not no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.config, 255) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.out_index, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.command_count, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.data_writes, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.commands, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.reads, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.writes, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.irqs, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.dropped, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.acks, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.irq_level, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.last_command, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.inbuf, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.self_test_seq, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.self_test_token, PS2_MASK_CAP) is no then
            give back no
        end
        if pk_is_bounded_int(fc_ctrl.resyncs, PS2_MASK_CAP) is no then
            give back no
        end
        if fc_ctrl.out_index is not 0 then
            give back no
        end
        set fc_out_len to length(fc_ctrl.out)
        if fc_out_len > PS2_OUT_CAP then
            give back no
        end
        if fc_out_len is not length(fc_ctrl.response_flags) then
            give back no
        end
        if fc_ctrl.pending is not "" and fc_ctrl.pending is not "write_config" and fc_ctrl.pending is not "write_kbd_out" and fc_ctrl.pending is not "write_aux_out" and fc_ctrl.pending is not "set_leds" then
            give back no
        end
        if fc_ctrl.pending is "" and fc_ctrl.inbuf is not 0 then
            give back no
        end
        if fc_ctrl.pending is not "" and fc_ctrl.inbuf < 1 then
            give back no
        end
        if fc_ctrl.pending is not "" and fc_ctrl.inbuf > 1 then
            give back no
        end
        set fc_irq_bit to 0
        if fc_ctrl.irq_enabled is yes then
            set fc_irq_bit to 1
        end
        if fc_ctrl.config - floor(fc_ctrl.config / 2) * 2 is not fc_irq_bit then
            give back no
        end
        set fc_kbd_bit to 1
        if fc_ctrl.keyboard_enabled is yes then
            set fc_kbd_bit to 0
        end
        if floor(fc_ctrl.config / 16) - floor(fc_ctrl.config / 32) * 2 is not fc_kbd_bit then
            give back no
        end
        if fc_out_len is 1 then
            if pk_is_bounded_int(fc_ctrl.out[0], 255) is no then
                give back no
            end
            if fc_ctrl.response_flags[0] is not yes and fc_ctrl.response_flags[0] is not no then
                give back no
            end
        end
        give back yes
    end
    to pk_controller_desynced(ds_ctrl)
        if pk_controller_shape(ds_ctrl) is no then
            give back no
        end
        set ds_out_list to no
        if is_list(ds_ctrl.out) is yes then
            set ds_out_list to yes
        end
        set ds_out_ok to ds_out_list
        if ds_ctrl.out is nothing then
            set ds_out_ok to yes
        end
        set ds_flags_list to no
        if is_list(ds_ctrl.response_flags) is yes then
            set ds_flags_list to yes
        end
        set ds_flags_ok to ds_flags_list
        if ds_ctrl.response_flags is nothing then
            set ds_flags_ok to yes
        end
        if ds_out_ok is no or ds_flags_ok is no then
            give back yes
        end
        if ds_out_list is yes and ds_flags_list is yes then
            if length(ds_ctrl.out) is not length(ds_ctrl.response_flags) then
                give back yes
            end
            give back no
        end
        if ds_out_list is no and ds_flags_list is no then
            give back no
        end
        give back yes
    end
    to pk_controller_shape(cs_value)
        if cs_value is nothing then
            give back no
        end
        if is_list(cs_value) is yes then
            give back no
        end
        if is_text(cs_value) is yes then
            give back no
        end
        if is_number(cs_value) is yes then
            give back no
        end
        if cs_value is yes then
            give back no
        end
        if cs_value is no then
            give back no
        end
        if cs_value.kind is not "i8042" then
            give back no
        end
        give back yes
    end
    to pk_controller_sane(cs_value)
        if pk_controller_fast_ok(cs_value) is yes then
            give back cs_value
        end
        if pk_controller_shape(cs_value) is no then
            set cs_fresh to controller_new()
            set cs_fresh.bad_state to yes
            give back cs_fresh
        end
        set cs_value.config to pk_byte_wrap(pk_ensure_count(cs_value.config))
        set cs_value.pending to pk_ensure_text(cs_value.pending)
        set cs_value.command_count to pk_ensure_count(cs_value.command_count)
        set cs_value.data_writes to pk_ensure_count(cs_value.data_writes)
        set cs_value.commands to pk_ensure_count(cs_value.commands)
        set cs_value.reads to pk_ensure_count(cs_value.reads)
        set cs_value.writes to pk_ensure_count(cs_value.writes)
        set cs_value.irqs to pk_ensure_count(cs_value.irqs)
        set cs_value.dropped to pk_ensure_count(cs_value.dropped)
        set cs_value.acks to pk_ensure_count(cs_value.acks)
        set cs_value.irq_level to pk_ensure_count(cs_value.irq_level)
        set cs_value.last_command to pk_ensure_count(cs_value.last_command)
        set cs_was_desynced to pk_controller_desynced(cs_value)
        set cs_desync_pending to 0
        if cs_was_desynced is yes then
            if is_list(cs_value.out) is yes then
                set cs_desync_index to pk_clamped_index(cs_value.out_index, length(cs_value.out))
                set cs_desync_pending to length(cs_value.out) - cs_desync_index
            end
            if cs_value.bat_pending is yes then
                set cs_desync_pending to cs_desync_pending + 1
            end
        end
        set cs_value.out to pk_ensure_list(cs_value.out)
        set cs_value.response_flags to pk_ensure_list(cs_value.response_flags)
        if cs_was_desynced is yes then
            if cs_desync_pending < 0 then
                set cs_desync_pending to 0
            end
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_desync_pending)
            set cs_value.overrun to yes
            set cs_value.out to []
            set cs_value.response_flags to []
            set cs_value.out_index to 0
            set cs_value.bat_pending to no
            set cs_value.pending to ""
            set cs_value.inbuf to 0
            set cs_value.last_was_command to no
        end
        set cs_flags_aligned to no
        if length(cs_value.out) is length(cs_value.response_flags) then
            set cs_flags_aligned to yes
        end
        if cs_flags_aligned is no then
            set cs_desync_pending2 to length(cs_value.out)
            if length(cs_value.response_flags) > cs_desync_pending2 then
                set cs_desync_pending2 to length(cs_value.response_flags)
            end
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_desync_pending2)
            set cs_value.overrun to yes
            set cs_value.out to []
            set cs_value.response_flags to []
            set cs_value.out_index to 0
            set cs_value.bat_pending to no
            set cs_value.pending to ""
            set cs_value.inbuf to 0
            set cs_value.last_was_command to no
            set cs_flags_aligned to yes
        end
        if length(cs_value.out) > PS2_SCAN_CAP then
            set cs_out_scan_excess to length(cs_value.out) - PS2_SCAN_CAP
            set cs_value.out to pk_head_list(cs_value.out, PS2_SCAN_CAP)
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_out_scan_excess)
            set cs_value.overrun to yes
        end
        if length(cs_value.response_flags) > PS2_SCAN_CAP then
            set cs_value.response_flags to pk_head_list(cs_value.response_flags, PS2_SCAN_CAP)
        end
        set cs_raw_index to cs_value.out_index
        set cs_index_oob to no
        if is_number(cs_raw_index) is yes then
            if pk_is_nan(cs_raw_index) is no then
                if cs_raw_index > length(cs_value.out) then
                    set cs_index_oob to yes
                end
            end
        end
        set cs_value.response_flags to pk_response_flags_sane(cs_value.response_flags)
        set cs_out_fixed to []
        set cs_flags_fixed to []
        set cs_out_bad to 0
        set cs_out_i to 0
        while cs_out_i < length(cs_value.out)
            set cs_item to cs_value.out[cs_out_i]
            set cs_item_ok to no
            if is_number(cs_item) is yes then
                if floor(cs_item) is cs_item then
                    set cs_item_ok to yes
                end
            end
            if cs_item_ok is yes and pk_is_byte(cs_item) is yes then
                set cs_out_fixed to push(cs_out_fixed, floor(cs_item))
                if cs_flags_aligned is yes then
                    set cs_flags_fixed to push(cs_flags_fixed, cs_value.response_flags[cs_out_i])
                end
            else
                set cs_out_bad to cs_out_bad + 1
                if cs_flags_aligned is no then
                    set cs_out_fixed to push(cs_out_fixed, 0)
                end
            end
            set cs_out_i to cs_out_i + 1
        end
        if cs_out_bad > 0 then
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_out_bad)
            set cs_value.overrun to yes
        end
        set cs_value.out to cs_out_fixed
        if cs_flags_aligned is yes then
            set cs_value.response_flags to cs_flags_fixed
        end
        set cs_value.out_index to pk_clamped_index(cs_value.out_index, length(cs_value.out))
        if cs_index_oob is yes and cs_value.out_index > 0 then
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_value.out_index)
            set cs_value.overrun to yes
        end
        if length(cs_value.out) is length(cs_value.response_flags) and cs_value.out_index > 0 then
            set cs_value.out to pk_tail_list(cs_value.out, cs_value.out_index)
            set cs_value.response_flags to pk_tail_list(cs_value.response_flags, cs_value.out_index)
            set cs_value.out_index to 0
        end
        if length(cs_value.out) > PS2_OUT_CAP then
            set cs_out_excess to length(cs_value.out) - PS2_OUT_CAP
            set cs_value.out to pk_head_list(cs_value.out, PS2_OUT_CAP)
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_out_excess)
            set cs_value.overrun to yes
            set cs_value.out_index to pk_clamped_index(cs_value.out_index, length(cs_value.out))
        end
        if length(cs_value.response_flags) > PS2_OUT_CAP then
            set cs_value.response_flags to pk_head_list(cs_value.response_flags, PS2_OUT_CAP)
        end
        if pk_is_bool(cs_value.overrun) is no then
            set cs_value.overrun to no
        end
        if pk_is_bool(cs_value.bat_pending) is no then
            set cs_value.bat_pending to no
        end
        if pk_is_bool(cs_value.irq_enabled) is no then
            set cs_value.irq_enabled to no
        end
        if pk_is_bool(cs_value.keyboard_enabled) is no then
            set cs_value.keyboard_enabled to no
        end
        if pk_is_bool(cs_value.aux_enabled) is no then
            set cs_value.aux_enabled to no
        end
        if pk_is_bool(cs_value.self_test_ok) is no then
            set cs_value.self_test_ok to no
        end
        if pk_is_bool(cs_value.last_was_command) is no then
            set cs_value.last_was_command to no
        end
        set cs_value.inbuf to pk_ensure_count(cs_value.inbuf)
        set cs_value.self_test_seq to pk_ensure_count(cs_value.self_test_seq)
        set cs_value.self_test_token to pk_ensure_count(cs_value.self_test_token)
        set cs_value.resyncs to pk_ensure_count(cs_value.resyncs)
        if pk_is_bool(cs_value.bad_state) is no then
            if cs_value.bad_state is nothing then
                set cs_value.bad_state to no
            else
                set cs_value.bad_state to yes
            end
        end
        if cs_value.irq_enabled is yes then
            set cs_value.config to pk_set_bit(cs_value.config, 0, 1)
        else
            set cs_value.config to pk_set_bit(cs_value.config, 0, 0)
        end
        if cs_value.keyboard_enabled is yes then
            set cs_value.config to pk_set_bit(cs_value.config, 4, 0)
        else
            set cs_value.config to pk_set_bit(cs_value.config, 4, 1)
        end
        if cs_value.aux_enabled is no then
            if pk_bit_value(cs_value.config, 1) is 1 and pk_bit_value(cs_value.config, 2) is 0 then
                set cs_value.aux_enabled to yes
            end
        end
        if cs_value.aux_enabled is yes then
            set cs_value.config to pk_set_bit(cs_value.config, 1, 1)
            set cs_value.config to pk_set_bit(cs_value.config, 2, 0)
        else
            set cs_value.config to pk_set_bit(cs_value.config, 1, 0)
        end
        if cs_value.pending is not "" and cs_value.pending is not "write_config" and cs_value.pending is not "write_kbd_out" and cs_value.pending is not "write_aux_out" and cs_value.pending is not "set_leds" then
            set cs_value.pending to ""
            set cs_value.dropped to pk_sat_add(cs_value.dropped, 1)
        end
        if cs_value.pending is "" then
            set cs_value.inbuf to 0
        else
            set cs_value.inbuf to 1
        end
        give back cs_value
    end
    to pk_ensure_controller(ec_value)
        give back pk_controller_sane(ec_value)
    end
    to keyboard_attestation_mode()
        give back PS2_ATTEST_MODE
    end
    to pk_count_eq_ct_probe(ce_left, ce_right)
        set ce_valid to yes
        if pk_is_count(ce_left) is no then
            set ce_valid to no
        end
        if pk_is_count(ce_right) is no then
            set ce_valid to no
        end
        set ce_a to 0
        set ce_b to 0
        if ce_valid is yes then
            set ce_a to floor(ce_left)
            set ce_b to floor(ce_right)
        end
        set ce_diff to 0
        if ce_valid is no then
            set ce_diff to 1
        end
        set ce_i to 0
        while ce_i <= PS2_BIT_INDEX_MAX
            if ce_valid is yes then
                if pk_bit_value(ce_a, ce_i) is not pk_bit_value(ce_b, ce_i) then
                    set ce_diff to 1
                end
            end
            set ce_i to ce_i + 1
        end
        set ce_equal to no
        if ce_diff is 0 then
            set ce_equal to yes
        end
        give back {equal: ce_equal, probes: ce_i}
    end
    to pk_count_eq_ct(ce_left, ce_right)
        set ce_probe to pk_count_eq_ct_probe(ce_left, ce_right)
        give back ce_probe.equal
    end
    to pk_attest_mix(am_seq)
        if pk_is_count(am_seq) is no then
            give back 0
        end
        if am_seq < 1 then
            give back 0
        end
        set am_v to floor(am_seq)
        set am_mix to pk_sat_add(pk_sat_mul(am_v, 131), 7)
        set am_mix to pk_sat_add(am_mix, pk_sat_mul(pk_byte_wrap(am_v), 3))
        if am_mix is 0 then
            set am_mix to 1
        end
        give back am_mix
    end
    to pk_checksum_mix(cm_seq)
        give back pk_attest_mix(cm_seq)
    end
    to pk_count_eq_scan(ces_left, ces_right)
        give back pk_count_eq_ct(ces_left, ces_right)
    end
    to pk_byte_xor(bx_a, bx_b)
        if pk_is_byte(bx_a) is no or pk_is_byte(bx_b) is no then
            give back 0
        end
        set bx_left to floor(bx_a)
        set bx_right to floor(bx_b)
        set bx_place to 1
        set bx_out to 0
        set bx_i to 0
        while bx_i < 8
            set bx_abit to floor(bx_left / bx_place) % 2
            set bx_bbit to floor(bx_right / bx_place) % 2
            if bx_abit is not bx_bbit then
                set bx_out to bx_out + bx_place
            end
            set bx_place to bx_place * 2
            set bx_i to bx_i + 1
        end
        give back bx_out
    end
    to pk_bytes_from_ints(bi_items)
        if is_list(bi_items) is no then
            give back bytes_create(0)
        end
        set bi_list to bi_items
        set bi_count to length(bi_list)
        if bi_count > PS2_CHECKSUM_MSG_CAP then
            give back bytes_create(0)
        end
        set bi_i to 0
        while bi_i < bi_count
            if pk_is_byte(bi_list[bi_i]) is no then
                give back bytes_create(0)
            end
            set bi_i to bi_i + 1
        end
        set bi_buf to bytes_create(bi_count)
        set bi_i to 0
        while bi_i < bi_count
            set bi_buf to bytes_write_u8(bi_buf, bi_i, floor(bi_list[bi_i]))
            set bi_i to bi_i + 1
        end
        give back bi_buf
    end
    to pk_checksum_hash_bytes(ch_bytes)
        if is_list(ch_bytes) is no then
            give back 0
        end
        if length(ch_bytes) > PS2_CHECKSUM_MSG_CAP then
            give back 0
        end
        set ch_hash to 5381
        set ch_list to ch_bytes
        set ch_i to 0
        while ch_i < length(ch_list)
            set ch_b to ch_list[ch_i]
            if pk_is_byte(ch_b) is no then
                give back 0
            end
            set ch_hash to (ch_hash * 33 + floor(ch_b) + 1) % 4294967296
            set ch_i to ch_i + 1
        end
        if ch_hash is 0 then
            set ch_hash to 1
        end
        give back ch_hash
    end
    to pk_self_test_token(st_seq)
        if pk_is_count(st_seq) is no then
            give back 0
        end
        if st_seq < 1 then
            give back 0
        end
        set st_msg to []
        set st_domain to bytes_from_text(PS2_CHECKSUM_DOMAIN)
        set st_i to 0
        while st_i < length(st_domain)
            set st_msg to push(st_msg, st_domain[st_i])
            set st_i to st_i + 1
        end
        set st_msg to push(st_msg, 58)
        set st_n to floor(st_seq)
        if st_n is 0 then
            set st_msg to push(st_msg, 48)
        else
            set st_digits to []
            while st_n > 0
                set st_digit to st_n - floor(st_n / 10) * 10
                set st_digits to push(st_digits, 48 + st_digit)
                set st_n to floor(st_n / 10)
            end
            set st_i to length(st_digits) - 1
            while st_i >= 0
                set st_msg to push(st_msg, st_digits[st_i])
                set st_i to st_i - 1
            end
        end
        set st_hash to pk_checksum_hash_bytes(st_msg)
        set st_hash to (st_hash * 33 + 17) % 4294967296
        if st_hash is 0 then
            set st_hash to 1
        end
        give back st_hash
    end
    to pk_controller_attested(pa_ctrl)
        set pa_ctrl to pk_ensure_controller(pa_ctrl)
        if pa_ctrl.bad_state is yes then
            give back no
        end
        if pa_ctrl.self_test_ok is no then
            give back no
        end
        if pk_is_count(pa_ctrl.self_test_token) is no then
            give back no
        end
        if pa_ctrl.self_test_token < 1 then
            give back no
        end
        if pk_is_count(pa_ctrl.self_test_seq) is no then
            give back no
        end
        if pa_ctrl.self_test_seq is 0 then
            give back no
        end
        if pk_count_eq_ct(pa_ctrl.self_test_token, pk_self_test_token(pa_ctrl.self_test_seq)) is no then
            give back no
        end
        give back yes
    end
    to controller_resync(cr_ctrl)
        set cr_ctrl to pk_ensure_controller(cr_ctrl)
        set cr_ctrl.out to []
        set cr_ctrl.response_flags to []
        set cr_ctrl.out_index to 0
        set cr_ctrl.bat_pending to no
        set cr_ctrl.overrun to no
        set cr_ctrl.pending to ""
        set cr_ctrl.inbuf to 0
        set cr_ctrl.last_was_command to no
        set cr_ctrl.irq_level to 0
        set cr_ctrl.resyncs to pk_sat_add(cr_ctrl.resyncs, 1)
        give back cr_ctrl
    end
    to controller_has_output(c1_ctrl)
        set c1_ctrl to pk_ensure_controller(c1_ctrl)
        set c1_ctrl.out to pk_ensure_list(c1_ctrl.out)
        set c1_index to pk_clamped_index(c1_ctrl.out_index, length(c1_ctrl.out))
        if c1_index < length(c1_ctrl.out) then
            give back yes
        end
        if c1_ctrl.bat_pending is yes then
            give back yes
        end
        give back no
    end
    to controller_pending_output(c2_ctrl)
        set c2_ctrl to pk_ensure_controller(c2_ctrl)
        set c2_ctrl.out to pk_ensure_list(c2_ctrl.out)
        set c2_index to pk_clamped_index(c2_ctrl.out_index, length(c2_ctrl.out))
        set c2_pending to length(c2_ctrl.out) - c2_index
        if c2_ctrl.bat_pending is yes then
            set c2_pending to c2_pending + 1
        end
        give back c2_pending
    end
    to controller_status(c3_ctrl)
        set c3_ctrl to pk_ensure_controller(c3_ctrl)
        set c3_status to 0
        if c3_ctrl.self_test_ok is yes then
            set c3_status to c3_status + PS2_STATUS_SYS
        end
        set c3_out to pk_ensure_list(c3_ctrl.out)
        set c3_index to pk_clamped_index(c3_ctrl.out_index, length(c3_out))
        if c3_index < length(c3_out) then
            set c3_status to c3_status + PS2_STATUS_OBF
        end
        if c3_ctrl.overrun is yes then
            set c3_status to c3_status + PS2_STATUS_OVERRUN
        end
        if c3_ctrl.inbuf > 0 then
            set c3_status to c3_status + PS2_STATUS_IBF
        end
        if c3_ctrl.keyboard_enabled is no then
            set c3_status to c3_status + PS2_STATUS_KBD_LOCK
        end
        if c3_ctrl.last_was_command is yes then
            set c3_status to c3_status + PS2_STATUS_CMD
        end
        give back c3_status
    end
    to controller_read_status(c4_ctrl)
        set c4_ctrl to pk_ensure_controller(c4_ctrl)
        set c4_status to controller_status(c4_ctrl)
        set c4_ctrl.reads to pk_sat_add(c4_ctrl.reads, 1)
        give back {ok: yes, controller: c4_ctrl, value: c4_status, reason: "ok"}
    end
    to controller_irq_line(c8_ctrl)
        set c8_ctrl to pk_ensure_controller(c8_ctrl)
        if c8_ctrl.irq_enabled is no then
            give back 0
        end
        if c8_ctrl.keyboard_enabled is no then
            give back 0
        end
        if controller_has_output(c8_ctrl) is yes then
            give back 1
        end
        give back 0
    end
    to controller_note_irq(c5a_ctrl)
        set c5a_ctrl to pk_ensure_controller(c5a_ctrl)
        set c5a_line to controller_irq_line(c5a_ctrl)
        if c5a_line is 1 and c5a_ctrl.irq_level is 0 then
            set c5a_ctrl.irqs to pk_sat_add(c5a_ctrl.irqs, 1)
        end
        set c5a_ctrl.irq_level to c5a_line
        give back c5a_ctrl
    end
    to controller_try_push_marked(c5_ctrl, c5_value, c5_response)
        set c5_pre_desync to pk_controller_desynced(c5_ctrl)
        set c5_ctrl to pk_ensure_controller(c5_ctrl)
        if c5_pre_desync is yes or c5_ctrl.bad_state is yes then
            set c5_ctrl.dropped to pk_sat_add(c5_ctrl.dropped, 1)
            set c5_ctrl.overrun to yes
            set c5_ctrl to controller_note_irq(c5_ctrl)
            give back {ok: no, controller: c5_ctrl, value: 0, reason: "bad_controller_state"}
        end
        if pk_is_byte(c5_value) is no then
            set c5_ctrl.dropped to pk_sat_add(c5_ctrl.dropped, 1)
            give back {ok: no, controller: c5_ctrl, value: 0, reason: "bad_byte"}
        end
        set c5_ctrl.out to pk_ensure_list(c5_ctrl.out)
        set c5_ctrl.response_flags to pk_ensure_list(c5_ctrl.response_flags)
        set c5_index to pk_clamped_index(c5_ctrl.out_index, length(c5_ctrl.out))
        if c5_index > 0 then
            set c5_ctrl.out to pk_tail_list(c5_ctrl.out, c5_index)
            set c5_ctrl.response_flags to pk_tail_list(c5_ctrl.response_flags, c5_index)
            set c5_index to 0
        end
        set c5_ctrl.out_index to c5_index
        if length(c5_ctrl.out) >= PS2_OUT_CAP then
            set c5_ctrl.overrun to yes
            set c5_ctrl.dropped to pk_sat_add(c5_ctrl.dropped, 1)
            set c5_ctrl to controller_note_irq(c5_ctrl)
            give back {ok: no, controller: c5_ctrl, value: 0, reason: "overrun"}
        end
        set c5_ctrl.out to push(c5_ctrl.out, floor(c5_value))
        set c5_ctrl.response_flags to push(c5_ctrl.response_flags, pk_fail_closed_flag(c5_response))
        set c5_ctrl to controller_note_irq(c5_ctrl)
        give back {ok: yes, controller: c5_ctrl, value: floor(c5_value), reason: "ok"}
    end
    to controller_try_push_output(c5_ctrl, c5_value)
        if pk_controller_desynced(c5_ctrl) is yes then
            give back controller_try_push_marked(c5_ctrl, c5_value, no)
        end
        set c5_ctrl to pk_ensure_controller(c5_ctrl)
        if c5_ctrl.keyboard_enabled is no then
            if pk_is_byte(c5_value) is yes then
                set c5_ctrl.dropped to pk_sat_add(c5_ctrl.dropped, 1)
                give back {ok: no, controller: c5_ctrl, value: 0, reason: "keyboard_disabled"}
            end
        end
        give back controller_try_push_marked(c5_ctrl, c5_value, no)
    end
    to controller_try_push_response(c5r_ctrl, c5r_value)
        give back controller_try_push_marked(c5r_ctrl, c5r_value, yes)
    end
    to controller_push_output(c5p_ctrl, c5p_value)
        set c5p_result to controller_try_push_output(c5p_ctrl, c5p_value)
        give back c5p_result.controller
    end
    to controller_read_data(c6_ctrl)
        set c6_pre_desync to pk_controller_desynced(c6_ctrl)
        set c6_ctrl to pk_ensure_controller(c6_ctrl)
        set c6_ctrl.out to pk_ensure_list(c6_ctrl.out)
        if is_list(c6_ctrl.response_flags) is no then
            set c6_ctrl.response_flags to []
        end
        set c6_ctrl.response_flags to pk_response_flags_sane(c6_ctrl.response_flags)
        set c6_index to pk_clamped_index(c6_ctrl.out_index, length(c6_ctrl.out))
        set c6_ctrl.out_index to c6_index
        if c6_pre_desync is yes or c6_ctrl.bad_state is yes then
            set c6_ctrl.out to []
            set c6_ctrl.response_flags to []
            set c6_ctrl.out_index to 0
            set c6_ctrl.bat_pending to no
            set c6_ctrl.pending to ""
            set c6_ctrl.inbuf to 0
            set c6_ctrl.last_was_command to no
            set c6_ctrl.reads to pk_sat_add(c6_ctrl.reads, 1)
            set c6_ctrl to controller_note_irq(c6_ctrl)
            give back {ok: no, controller: c6_ctrl, value: 0, reason: "bad_controller_state", response: no}
        end
        if length(c6_ctrl.response_flags) is not length(c6_ctrl.out) then
            set c6_desync_dropped to length(c6_ctrl.out) - c6_index
            if c6_desync_dropped < 0 then
                set c6_desync_dropped to 0
            end
            set c6_ctrl.dropped to pk_sat_add(c6_ctrl.dropped, c6_desync_dropped)
            if c6_desync_dropped > 0 then
                set c6_ctrl.overrun to yes
            end
            set c6_ctrl.out to []
            set c6_ctrl.response_flags to []
            set c6_ctrl.out_index to 0
            set c6_ctrl.reads to pk_sat_add(c6_ctrl.reads, 1)
            set c6_ctrl to controller_note_irq(c6_ctrl)
            give back {ok: no, controller: c6_ctrl, value: 0, reason: "bad_controller_state", response: no}
        end
        if c6_index >= length(c6_ctrl.out) then
            set c6_ctrl.out to []
            set c6_ctrl.response_flags to []
            set c6_ctrl.out_index to 0
            if c6_ctrl.bat_pending is yes then
                set c6_ctrl.bat_pending to no
                if c6_ctrl.overrun is yes then
                    set c6_ctrl.dropped to pk_sat_add(c6_ctrl.dropped, 1)
                end
                set c6_ctrl.overrun to no
                set c6_ctrl.reads to pk_sat_add(c6_ctrl.reads, 1)
                set c6_ctrl to controller_note_irq(c6_ctrl)
                give back {ok: yes, controller: c6_ctrl, value: PS2_BAT, reason: "bat", response: yes}
            end
            set c6_ctrl to controller_note_irq(c6_ctrl)
            set c6_ctrl.reads to pk_sat_add(c6_ctrl.reads, 1)
            give back {ok: no, controller: c6_ctrl, value: 0, reason: "empty", response: no}
        end
        set c6_response to no
        if c6_index < length(c6_ctrl.response_flags) then
            set c6_response to pk_fail_closed_flag(c6_ctrl.response_flags[c6_index])
        end
        set c6_value to c6_ctrl.out[c6_index]
        set c6_ctrl.out_index to c6_index + 1
        set c6_ctrl.reads to pk_sat_add(c6_ctrl.reads, 1)
        set c6_ctrl.overrun to no
        if c6_ctrl.out_index >= length(c6_ctrl.out) then
            set c6_ctrl.out to []
            set c6_ctrl.response_flags to []
            set c6_ctrl.out_index to 0
        end
        if c6_ctrl.bat_pending is yes then
            set c6_ctrl.bat_pending to no
            set c6_bat to controller_try_push_response(c6_ctrl, PS2_BAT)
            set c6_ctrl to c6_bat.controller
        end
        set c6_ctrl to controller_note_irq(c6_ctrl)
        give back {ok: yes, controller: c6_ctrl, value: c6_value, reason: "ok", response: c6_response}
    end
    to controller_read(c7_ctrl)
        give back controller_read_data(c7_ctrl)
    end
    to controller_command(c9_ctrl, c9_command)
        set c9_pre_desync to pk_controller_desynced(c9_ctrl)
        set c9_ctrl to pk_ensure_controller(c9_ctrl)
        if c9_pre_desync is yes or c9_ctrl.bad_state is yes then
            set c9_ctrl.dropped to pk_sat_add(c9_ctrl.dropped, 1)
            set c9_ctrl.overrun to yes
            set c9_ctrl to controller_note_irq(c9_ctrl)
            give back {ok: no, controller: c9_ctrl, response: -1, reason: "bad_controller_state"}
        end
        if pk_is_byte(c9_command) is no then
            set c9_ctrl.dropped to pk_sat_add(c9_ctrl.dropped, 1)
            give back {ok: no, controller: c9_ctrl, response: -1, reason: "bad_command"}
        end
        if c9_ctrl.pending is not "" then
            set c9_ctrl.dropped to pk_sat_add(c9_ctrl.dropped, 1)
            give back {ok: no, controller: c9_ctrl, response: -1, reason: "command_pending"}
        end
        set c9_cmd to floor(c9_command)
        set c9_prev_commands to c9_ctrl.commands
        set c9_prev_last to c9_ctrl.last_command
        set c9_prev_was to c9_ctrl.last_was_command
        set c9_ctrl.commands to pk_sat_add(c9_ctrl.commands, 1)
        set c9_ctrl.last_command to c9_cmd
        set c9_ctrl.last_was_command to yes
        if c9_cmd is PS2_CMD_READ_CONFIG then
            set c9_push to controller_try_push_response(c9_ctrl, c9_ctrl.config)
            set c9_ctrl to c9_push.controller
            if c9_push.ok is no then
                set c9_ctrl.commands to c9_prev_commands
                set c9_ctrl.last_command to c9_prev_last
                set c9_ctrl.last_was_command to c9_prev_was
                give back {ok: no, controller: c9_ctrl, response: c9_ctrl.config, reason: c9_push.reason}
            end
            give back {ok: yes, controller: c9_ctrl, response: c9_ctrl.config, reason: "read_config"}
        end
        if c9_cmd is PS2_CMD_WRITE_CONFIG then
            set c9_ctrl.pending to "write_config"
            set c9_ctrl.inbuf to 1
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "pending_config"}
        end
        if c9_cmd is PS2_CMD_SELF_TEST then
            set c9_push to controller_try_push_response(c9_ctrl, PS2_SELFTEST_OK)
            set c9_ctrl to c9_push.controller
            if c9_push.ok is no then
                set c9_ctrl.self_test_ok to no
                set c9_ctrl.self_test_token to 0
                set c9_ctrl.commands to c9_prev_commands
                set c9_ctrl.last_command to c9_prev_last
                set c9_ctrl.last_was_command to c9_prev_was
                give back {ok: no, controller: c9_ctrl, response: PS2_SELFTEST_OK, reason: c9_push.reason}
            end
            set c9_ctrl.self_test_ok to yes
            set c9_ctrl.self_test_seq to pk_sat_add(c9_ctrl.self_test_seq, 1)
            set c9_ctrl.self_test_token to pk_self_test_token(c9_ctrl.self_test_seq)
            give back {ok: yes, controller: c9_ctrl, response: PS2_SELFTEST_OK, reason: "self_test"}
        end
        if c9_cmd is PS2_CMD_IFACE_TEST then
            set c9_push to controller_try_push_response(c9_ctrl, PS2_IFACE_OK)
            set c9_ctrl to c9_push.controller
            if c9_push.ok is no then
                set c9_ctrl.commands to c9_prev_commands
                set c9_ctrl.last_command to c9_prev_last
                set c9_ctrl.last_was_command to c9_prev_was
                give back {ok: no, controller: c9_ctrl, response: PS2_IFACE_OK, reason: c9_push.reason}
            end
            give back {ok: yes, controller: c9_ctrl, response: PS2_IFACE_OK, reason: "iface_test"}
        end
        if c9_cmd is PS2_CMD_DISABLE_KBD then
            set c9_ctrl.keyboard_enabled to no
            set c9_ctrl.config to pk_set_bit(c9_ctrl.config, 4, 1)
            set c9_ctrl to controller_note_irq(c9_ctrl)
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "keyboard_disabled"}
        end
        if c9_cmd is PS2_CMD_ENABLE_KBD then
            set c9_ctrl.keyboard_enabled to yes
            set c9_ctrl.config to pk_set_bit(c9_ctrl.config, 4, 0)
            set c9_ctrl to controller_note_irq(c9_ctrl)
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "keyboard_enabled"}
        end
        if c9_cmd is PS2_CMD_WRITE_KBD_OUT then
            set c9_ctrl.pending to "write_kbd_out"
            set c9_ctrl.inbuf to 1
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "pending_kbd_out"}
        end
        if c9_cmd is PS2_CMD_WRITE_AUX_OUT then
            set c9_ctrl.pending to "write_aux_out"
            set c9_ctrl.inbuf to 1
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "pending_aux_out"}
        end
        if c9_cmd is PS2_CMD_WRITE_KBD_IN then
            set c9_ctrl.dropped to pk_sat_add(c9_ctrl.dropped, 1)
            set c9_ctrl.commands to c9_prev_commands
            set c9_ctrl.last_command to c9_prev_last
            set c9_ctrl.last_was_command to c9_prev_was
            give back {ok: no, controller: c9_ctrl, response: -1, reason: "unsupported_command"}
        end
        if c9_cmd is PS2_CMD_RESET then
            set c9_out_list to pk_ensure_list(c9_ctrl.out)
            set c9_out_index to pk_clamped_index(c9_ctrl.out_index, length(c9_out_list))
            set c9_unread to length(c9_out_list) - c9_out_index
            if c9_unread < 0 then
                set c9_unread to 0
            end
            if c9_unread > 0 then
                set c9_ctrl.dropped to pk_sat_add(c9_ctrl.dropped, c9_unread)
            end
            set c9_ctrl.out to []
            set c9_ctrl.response_flags to []
            set c9_ctrl.out_index to 0
            set c9_ctrl.overrun to yes
            if c9_unread is 0 then
                set c9_ctrl.overrun to no
            end
            set c9_ctrl.config to 0
            set c9_ctrl.pending to ""
            set c9_ctrl.inbuf to 0
            set c9_ctrl.irq_enabled to no
            set c9_ctrl.irq_level to 0
            set c9_ctrl.keyboard_enabled to yes
            set c9_ctrl.aux_enabled to no
            set c9_ctrl.self_test_ok to no
            set c9_ctrl.self_test_token to 0
            set c9_ctrl.bat_pending to yes
            set c9_push to controller_try_push_response(c9_ctrl, PS2_ACK)
            set c9_ctrl to c9_push.controller
            if c9_push.ok is no then
                set c9_ctrl.commands to c9_prev_commands
                set c9_ctrl.last_command to c9_prev_last
                set c9_ctrl.last_was_command to c9_prev_was
                give back {ok: no, controller: c9_ctrl, response: PS2_ACK, reason: c9_push.reason}
            end
            give back {ok: yes, controller: c9_ctrl, response: PS2_ACK, reason: "reset"}
        end
        set c9_ctrl.dropped to pk_sat_add(c9_ctrl.dropped, 1)
        set c9_ctrl.commands to c9_prev_commands
        set c9_ctrl.last_command to c9_prev_last
        set c9_ctrl.last_was_command to c9_prev_was
        give back {ok: no, controller: c9_ctrl, response: -1, reason: "bad_command"}
    end
    to controller_write_data(c10_ctrl, c10_value)
        set c10_pre_desync to pk_controller_desynced(c10_ctrl)
        set c10_ctrl to pk_ensure_controller(c10_ctrl)
        if c10_pre_desync is yes or c10_ctrl.bad_state is yes then
            set c10_ctrl.dropped to pk_sat_add(c10_ctrl.dropped, 1)
            set c10_ctrl.overrun to yes
            set c10_ctrl to controller_note_irq(c10_ctrl)
            give back {ok: no, controller: c10_ctrl, value: 0, reason: "bad_controller_state"}
        end
        if pk_is_byte(c10_value) is no then
            set c10_ctrl.dropped to pk_sat_add(c10_ctrl.dropped, 1)
            give back {ok: no, controller: c10_ctrl, value: 0, reason: "bad_byte"}
        end
        set c10_byte to floor(c10_value)
        set c10_ctrl.last_was_command to no
        set c10_ctrl.inbuf to 0
        if c10_ctrl.pending is "write_config" then
            set c10_ctrl.config to c10_byte
            if pk_bit_value(c10_byte, 0) is 1 then
                set c10_ctrl.irq_enabled to yes
            else
                set c10_ctrl.irq_enabled to no
            end
            if pk_bit_value(c10_byte, 4) is 1 then
                set c10_ctrl.keyboard_enabled to no
            else
                set c10_ctrl.keyboard_enabled to yes
            end
            set c10_ctrl.aux_enabled to no
            if pk_bit_value(c10_byte, 1) is 1 and pk_bit_value(c10_byte, 2) is 0 then
                set c10_ctrl.aux_enabled to yes
            end
            set c10_ctrl.pending to ""
            set c10_ctrl.writes to pk_sat_add(c10_ctrl.writes, 1)
            set c10_ctrl.data_writes to pk_sat_add(c10_ctrl.data_writes, 1)
            set c10_ctrl.acks to pk_sat_add(c10_ctrl.acks, 1)
            set c10_ctrl to controller_note_irq(c10_ctrl)
            give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "write_config"}
        end
        if c10_ctrl.pending is "write_kbd_out" then
            set c10_push to controller_try_push_output(c10_ctrl, c10_byte)
            set c10_ctrl to c10_push.controller
            set c10_ctrl.pending to ""
            if c10_push.ok is no then
                give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: c10_push.reason}
            end
            set c10_ctrl.writes to pk_sat_add(c10_ctrl.writes, 1)
            set c10_ctrl.data_writes to pk_sat_add(c10_ctrl.data_writes, 1)
            set c10_ctrl.acks to pk_sat_add(c10_ctrl.acks, 1)
            give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "write_kbd_out"}
        end
        if c10_ctrl.pending is "write_aux_out" then
            set c10_ctrl.pending to ""
            if c10_ctrl.aux_enabled is no then
                set c10_ctrl.dropped to pk_sat_add(c10_ctrl.dropped, 1)
                give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: "aux_disabled"}
            end
            set c10_ctrl.writes to pk_sat_add(c10_ctrl.writes, 1)
            set c10_ctrl.data_writes to pk_sat_add(c10_ctrl.data_writes, 1)
            set c10_ctrl.acks to pk_sat_add(c10_ctrl.acks, 1)
            give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "write_aux_out"}
        end
        if c10_ctrl.pending is "set_leds" then
            set c10_ctrl.pending to ""
            if c10_ctrl.keyboard_enabled is no then
                set c10_ctrl.dropped to pk_sat_add(c10_ctrl.dropped, 1)
                give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: "keyboard_disabled"}
            end
            set c10_led to c10_byte - floor(c10_byte / 8) * 8
            set c10_ctrl.writes to pk_sat_add(c10_ctrl.writes, 1)
            set c10_ctrl.data_writes to pk_sat_add(c10_ctrl.data_writes, 1)
            set c10_ctrl.acks to pk_sat_add(c10_ctrl.acks, 1)
            give back {ok: yes, controller: c10_ctrl, value: c10_led, reason: "set_leds"}
        end
        if c10_ctrl.keyboard_enabled is no then
            set c10_ctrl.dropped to pk_sat_add(c10_ctrl.dropped, 1)
            give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: "keyboard_disabled"}
        end
        set c10_ctrl.writes to pk_sat_add(c10_ctrl.writes, 1)
        set c10_ctrl.data_writes to pk_sat_add(c10_ctrl.data_writes, 1)
        set c10_ctrl.acks to pk_sat_add(c10_ctrl.acks, 1)
        if c10_byte is 237 then
            set c10_ctrl.pending to "set_leds"
            set c10_ctrl.inbuf to 1
        end
        give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "keyboard_command"}
    end
    to controller_receive(c11_ctrl, c11_byte)
        set c11_pre_desync to pk_controller_desynced(c11_ctrl)
        set c11_ctrl to pk_ensure_controller(c11_ctrl)
        if c11_pre_desync is yes or c11_ctrl.bad_state is yes then
            set c11_ctrl.dropped to pk_sat_add(c11_ctrl.dropped, 1)
            set c11_ctrl.overrun to yes
            set c11_ctrl.out to []
            set c11_ctrl.response_flags to []
            set c11_ctrl.out_index to 0
            set c11_ctrl.bat_pending to no
            set c11_ctrl.pending to ""
            set c11_ctrl.inbuf to 0
            set c11_ctrl.last_was_command to no
            set c11_ctrl to controller_note_irq(c11_ctrl)
            give back {ok: no, controller: c11_ctrl, value: 0, irq: controller_irq_line(c11_ctrl), reason: "bad_controller_state"}
        end
        if pk_is_byte(c11_byte) is no then
            set c11_ctrl.dropped to pk_sat_add(c11_ctrl.dropped, 1)
            give back {ok: no, controller: c11_ctrl, value: 0, irq: controller_irq_line(c11_ctrl), reason: "bad_byte"}
        end
        if c11_ctrl.keyboard_enabled is no then
            set c11_ctrl.dropped to pk_sat_add(c11_ctrl.dropped, 1)
            set c11_ctrl to controller_note_irq(c11_ctrl)
            give back {ok: no, controller: c11_ctrl, value: 0, irq: controller_irq_line(c11_ctrl), reason: "keyboard_disabled"}
        end
        set c11_ctrl.out to pk_ensure_list(c11_ctrl.out)
        set c11_ctrl.response_flags to pk_ensure_list(c11_ctrl.response_flags)
        set c11_index to pk_clamped_index(c11_ctrl.out_index, length(c11_ctrl.out))
        set c11_ctrl.out_index to c11_index
        set c11_has to no
        if c11_index < length(c11_ctrl.out) then
            set c11_has to yes
        end
        if c11_ctrl.bat_pending is yes then
            set c11_has to yes
        end
        if c11_has is yes then
            set c11_ctrl.overrun to yes
            set c11_ctrl.dropped to pk_sat_add(c11_ctrl.dropped, 1)
            set c11_line to 0
            if c11_ctrl.irq_enabled is yes then
                set c11_line to 1
            end
            if c11_line is 1 and c11_ctrl.irq_level is 0 then
                set c11_ctrl.irqs to pk_sat_add(c11_ctrl.irqs, 1)
            end
            set c11_ctrl.irq_level to c11_line
            give back {ok: no, controller: c11_ctrl, value: 0, irq: c11_line, reason: "overrun"}
        end
        set c11_byte to floor(c11_byte)
        if c11_index > 0 then
            set c11_ctrl.out to pk_tail_list(c11_ctrl.out, c11_index)
            set c11_ctrl.response_flags to pk_tail_list(c11_ctrl.response_flags, c11_index)
            set c11_ctrl.out_index to 0
        end
        set c11_ctrl.out to push(c11_ctrl.out, c11_byte)
        set c11_ctrl.response_flags to push(c11_ctrl.response_flags, no)
        set c11_ctrl.last_was_command to no
        set c11_line to 0
        if c11_ctrl.irq_enabled is yes then
            set c11_line to 1
        end
        if c11_line is 1 and c11_ctrl.irq_level is 0 then
            set c11_ctrl.irqs to pk_sat_add(c11_ctrl.irqs, 1)
        end
        set c11_ctrl.irq_level to c11_line
        give back {ok: yes, controller: c11_ctrl, value: c11_byte, irq: c11_line, reason: "ok"}
    end
    to controller_stats(c12_ctrl)
        set c12_ctrl to pk_ensure_controller(c12_ctrl)
        give back {commands: c12_ctrl.commands, data_writes: c12_ctrl.data_writes, reads: c12_ctrl.reads, writes: c12_ctrl.writes, irqs: c12_ctrl.irqs, dropped: c12_ctrl.dropped, acks: c12_ctrl.acks, pending_output: controller_pending_output(c12_ctrl), irq_enabled: c12_ctrl.irq_enabled, keyboard_enabled: c12_ctrl.keyboard_enabled, self_test_ok: c12_ctrl.self_test_ok, config: c12_ctrl.config}
    end
    to keyboard_new()
        give back {kind: "ps2-keyboard", controller: controller_new(), scancode_set: PS2_SCANCODE_SET, set_error: no, set1_names: pk_set1_names(), set1_ext_names: pk_set1_ext_names(), set1_keypad_names: pk_set1_keypad_names(), set2_names: pk_set2_names(), set2_ext_names: pk_set2_ext_names(), extended: no, break_pending: no, pause_remaining: 0, pause_expected: [], pause_buffer: [], pause_seq: [], shift: no, ctrl: no, alt: no, left_shift: no, right_shift: no, left_ctrl: no, right_ctrl: no, left_alt: no, right_alt: no, caps: no, num: no, num_explicit: no, scroll: no, init: no, init_reason: "", failed_closed: no, self_test: no, interface_ok: no, config: 0, leds: 0, led_writes: 0, bytes: 0, makes: 0, breaks: 0, unknown: 0, irqs: 0, handled: 0, reads: 0, dropped: 0, overflow: 0, inbox: [], led_pending: no, events: [], queue: [], queue_index: 0, typed: "", typed_chars: 0, typed_bytes: 0, typed_ascii: yes, typed_verified: "", typed_verified_bytes: 0, typed_verified_ascii: yes, pressed: [], resyncs: 0, attested: no, attest_token: 0, gate_fail_sig: 0, bad_state: no, last_event: nothing}
    end
    to new_keyboard()
        give back keyboard_new()
    end
    to pk_keyboard_shape(ks_value)
        if ks_value is nothing then
            give back no
        end
        if is_list(ks_value) is yes then
            give back no
        end
        if is_text(ks_value) is yes then
            give back no
        end
        if is_number(ks_value) is yes then
            give back no
        end
        if ks_value is yes then
            give back no
        end
        if ks_value is no then
            give back no
        end
        if ks_value.kind is not "ps2-keyboard" then
            give back no
        end
        give back yes
    end
    to pk_name_entry_has_control(nc_text)
        set nc_value to pk_ensure_text(nc_text)
        if pk_text_printable_ascii(nc_value) is no then
            give back yes
        end
        give back no
    end
    to pk_name_entry_needs_cap(nc_text)
        set nc_value to pk_ensure_text(nc_text)
        if length(nc_value) > PS2_QUEUE_ENTRY_CAP then
            give back yes
        end
        set nc_bytes to bytes_from_text(nc_value)
        if length(nc_bytes) > PS2_QUEUE_ENTRY_CAP then
            give back yes
        end
        if length(nc_bytes) is length(nc_value) then
            set nc_b_i to 0
            while nc_b_i < length(nc_bytes)
                set nc_b to nc_bytes[nc_b_i]
                if is_number(nc_b) is no then
                    give back yes
                end
                if nc_b >= 32 and nc_b <= 126 then
                    if floor(nc_b) is not nc_b then
                        give back yes
                    end
                else
                    give back yes
                end
                set nc_b_i to nc_b_i + 1
            end
            give back no
        end
        set nc_fold to pk_text_fold_fullwidth(nc_value)
        if nc_fold.changed is yes then
            give back yes
        end
        if pk_text_is_ascii(nc_fold.text) is no then
            give back yes
        end
        give back pk_name_entry_has_control(nc_fold.text)
    end
    to pk_name_entry_clean(nc_entry)
        if is_text(nc_entry) is no then
            give back ""
        end
        set nc_entry to pk_cap_text_bytes(nc_entry, PS2_QUEUE_ENTRY_CAP * 4)
        set nc_fold to pk_text_fold_fullwidth(nc_entry)
        set nc_text to nc_fold.text
        if pk_text_is_ascii(nc_text) is no then
            give back ""
        end
        if pk_text_within_bytes(nc_text, PS2_QUEUE_ENTRY_CAP) is no then
            set nc_text to pk_cap_text(nc_text, PS2_QUEUE_ENTRY_CAP)
        end
        if pk_name_entry_has_control(nc_text) is yes then
            give back ""
        end
        give back nc_text
    end
    to pk_name_tables_fast_ok(nf_keyboard, nf_code)
        if pk_name_table_entry_fast_ok(nf_keyboard.set2_names, nf_code) is no then
            give back no
        end
        if pk_name_table_entry_fast_ok(nf_keyboard.set2_ext_names, nf_code) is no then
            give back no
        end
        give back yes
    end
    to pk_name_table_entry_fast_ok(nt_table, nt_code)
        if is_list(nt_table) is no then
            give back no
        end
        if length(nt_table) > 128 then
            give back no
        end
        if pk_is_count(nt_code) is no then
            give back no
        end
        if nt_code >= length(nt_table) then
            give back yes
        end
        set nt_entry to nt_table[floor(nt_code)]
        if is_text(nt_entry) is no then
            give back no
        end
        if length(nt_entry) > PS2_QUEUE_ENTRY_CAP then
            give back no
        end
        if pk_text_printable_ascii(nt_entry) is no then
            give back no
        end
        give back yes
    end
    to pk_sane_name_table(nt_table)
        if is_list(nt_table) is no then
            give back []
        end
        set nt_len to length(nt_table)
        set nt_need to no
        if nt_len > 128 then
            set nt_need to yes
        end
        set nt_scan to nt_len
        if nt_scan > 128 then
            set nt_scan to 128
        end
        set nt_i to 0
        while nt_i < nt_scan
            set nt_entry to nt_table[nt_i]
            if is_text(nt_entry) is no then
                set nt_need to yes
            else
                if pk_name_entry_needs_cap(nt_entry) is yes then
                    set nt_need to yes
                end
            end
            set nt_i to nt_i + 1
        end
        if nt_need is no then
            give back nt_table
        end
        set nt_out to []
        set nt_i to 0
        while nt_i < nt_scan
            set nt_entry to nt_table[nt_i]
            if is_text(nt_entry) is yes then
                set nt_clean to pk_name_entry_clean(nt_entry)
                set nt_out to push(nt_out, nt_clean)
            else
                set nt_out to push(nt_out, "")
            end
            set nt_i to nt_i + 1
        end
        give back nt_out
    end
    to pk_pressed_sane(ps_keyboard)
        if pk_pressed_fast_ok(ps_keyboard.pressed) is yes then
            give back ps_keyboard
        end
        set ps_source to ps_keyboard.pressed
        if is_list(ps_source) is no then
            if ps_source is not nothing then
                set ps_keyboard.dropped to pk_sat_add(ps_keyboard.dropped, 1)
            end
            set ps_keyboard.pressed to []
            give back ps_keyboard
        end
        set ps_total to length(ps_source)
        set ps_limit to ps_total
        set ps_dropped to 0
        if ps_total > 128 then
            set ps_dropped to ps_total - 128
            set ps_limit to 128
        end
        set ps_out to []
        set ps_i to 0
        while ps_i < ps_limit
            set ps_entry to ps_source[ps_i]
            set ps_keep to no
            if is_text(ps_entry) is yes then
                if length(ps_entry) > 0 then
                    if length(ps_entry) <= 32 then
                        if pk_text_is_ascii(ps_entry) is yes then
                            set ps_ok_chars to yes
                            set ps_pb to bytes_from_text(ps_entry)
                            set ps_ci to 0
                            while ps_ci < length(ps_pb)
                                set ps_b to ps_pb[ps_ci]
                                if is_number(ps_b) is no then
                                    set ps_ok_chars to no
                                else
                                    if pk_is_nan(ps_b) is yes then
                                        set ps_ok_chars to no
                                    else
                                        if floor(ps_b) is not ps_b then
                                            set ps_ok_chars to no
                                        else
                                            if floor(ps_b) < 32 or floor(ps_b) > 126 then
                                                set ps_ok_chars to no
                                            end
                                        end
                                    end
                                end
                                set ps_ci to ps_ci + 1
                            end
                            if ps_ok_chars is yes then
                                set ps_keep to yes
                            end
                        end
                    end
                end
            end
            if ps_keep is yes then
                set ps_dup to no
                set ps_j to 0
                while ps_j < length(ps_out)
                    if ps_out[ps_j] is ps_entry then
                        set ps_dup to yes
                    end
                    set ps_j to ps_j + 1
                end
                if ps_dup is yes then
                    set ps_dropped to ps_dropped + 1
                else
                    if length(ps_out) < 128 then
                        set ps_out to push(ps_out, ps_entry)
                    else
                        set ps_dropped to ps_dropped + 1
                    end
                end
            else
                set ps_dropped to ps_dropped + 1
            end
            set ps_i to ps_i + 1
        end
        set ps_keyboard.pressed to ps_out
        if ps_dropped > 0 then
            set ps_keyboard.dropped to pk_sat_add(ps_keyboard.dropped, ps_dropped)
        end
        give back ps_keyboard
    end
    to pk_pressed_fast_ok(pf_pressed)
        if is_list(pf_pressed) is no then
            give back no
        end
        set pf_len to length(pf_pressed)
        if pf_len > 128 then
            give back no
        end
        set pf_i to 0
        while pf_i < pf_len
            set pf_entry to pf_pressed[pf_i]
            if is_text(pf_entry) is no then
                give back no
            end
            set pf_chars to length(pf_entry)
            if pf_chars is 0 or pf_chars > 32 then
                give back no
            end
            set pf_bytes to bytes_from_text(pf_entry)
            if length(pf_bytes) is not pf_chars then
                give back no
            end
            set pf_b to 0
            while pf_b < pf_chars
                set pf_code to pf_bytes[pf_b]
                if is_number(pf_code) is no then
                    give back no
                end
                if pk_is_nan(pf_code) is yes then
                    give back no
                end
                if floor(pf_code) is not pf_code then
                    give back no
                end
                if pf_code < 32 or pf_code > 126 then
                    give back no
                end
                set pf_b to pf_b + 1
            end
            set pf_j to 0
            while pf_j < pf_i
                if pf_pressed[pf_j] is pf_entry then
                    give back no
                end
                set pf_j to pf_j + 1
            end
            set pf_i to pf_i + 1
        end
        give back yes
    end
    to pk_sane_name_table_checked(nt_table, nt_default)
        if nt_table is nt_default then
            give back nt_table
        end
        give back pk_sane_name_table(nt_table)
    end
    to pk_keyboard_tables_sane(ts_keyboard)
        set ts_keyboard.set1_names to pk_sane_name_table_checked(ts_keyboard.set1_names, pk_set1_names())
        set ts_keyboard.set1_ext_names to pk_sane_name_table_checked(ts_keyboard.set1_ext_names, pk_set1_ext_names())
        set ts_keyboard.set1_keypad_names to pk_sane_name_table_checked(ts_keyboard.set1_keypad_names, pk_set1_keypad_names())
        set ts_keyboard.set2_names to pk_sane_name_table_checked(ts_keyboard.set2_names, pk_set2_names())
        set ts_keyboard.set2_ext_names to pk_sane_name_table_checked(ts_keyboard.set2_ext_names, pk_set2_ext_names())
        give back ts_keyboard
    end
    to pk_keyboard_sane_core(ks_keyboard)
        if pk_keyboard_shape(ks_keyboard) is no then
            give back keyboard_new()
        end
        set ks_pre_desync to no
        if pk_controller_shape(ks_keyboard.controller) is yes then
            if pk_controller_desynced(ks_keyboard.controller) is yes then
                set ks_pre_desync to yes
            end
        end
        set ks_keyboard.controller to pk_ensure_controller(ks_keyboard.controller)
        if ks_pre_desync is yes then
            set ks_keyboard.failed_closed to yes
        end
        set ks_scancode to ks_keyboard.scancode_set
        if ks_scancode is 1 or ks_scancode is 2 then
            set ks_keyboard.set_error to pk_fail_closed_flag(ks_keyboard.set_error)
        else
            if ks_scancode is nothing then
                set ks_keyboard.scancode_set to PS2_SCANCODE_SET
                set ks_keyboard.set_error to pk_fail_closed_flag(ks_keyboard.set_error)
            else
                set ks_keyboard.scancode_set to PS2_SCANCODE_SET
                set ks_keyboard.set_error to yes
            end
        end
        if pk_is_bool(ks_keyboard.extended) is no then
            set ks_keyboard.extended to no
        end
        if pk_is_bool(ks_keyboard.break_pending) is no then
            set ks_keyboard.break_pending to no
        end
        if pk_is_bool(ks_keyboard.shift) is no then
            set ks_keyboard.shift to no
        end
        if pk_is_bool(ks_keyboard.ctrl) is no then
            set ks_keyboard.ctrl to no
        end
        if pk_is_bool(ks_keyboard.alt) is no then
            set ks_keyboard.alt to no
        end
        if pk_is_bool(ks_keyboard.left_shift) is no then
            set ks_keyboard.left_shift to no
        end
        if pk_is_bool(ks_keyboard.right_shift) is no then
            set ks_keyboard.right_shift to no
        end
        if pk_is_bool(ks_keyboard.left_ctrl) is no then
            set ks_keyboard.left_ctrl to no
        end
        if pk_is_bool(ks_keyboard.right_ctrl) is no then
            set ks_keyboard.right_ctrl to no
        end
        if pk_is_bool(ks_keyboard.left_alt) is no then
            set ks_keyboard.left_alt to no
        end
        if pk_is_bool(ks_keyboard.right_alt) is no then
            set ks_keyboard.right_alt to no
        end
        if ks_keyboard.left_shift is yes or ks_keyboard.right_shift is yes then
            set ks_keyboard.shift to yes
        else
            set ks_keyboard.shift to no
        end
        if ks_keyboard.left_ctrl is yes or ks_keyboard.right_ctrl is yes then
            set ks_keyboard.ctrl to yes
        else
            set ks_keyboard.ctrl to no
        end
        if ks_keyboard.left_alt is yes or ks_keyboard.right_alt is yes then
            set ks_keyboard.alt to yes
        else
            set ks_keyboard.alt to no
        end
        if pk_is_bool(ks_keyboard.caps) is no then
            set ks_keyboard.caps to no
        end
        if pk_is_bool(ks_keyboard.num) is no then
            set ks_keyboard.num to no
        end
        if pk_is_bool(ks_keyboard.num_explicit) is no then
            set ks_keyboard.num_explicit to no
        end
        if pk_is_bool(ks_keyboard.scroll) is no then
            set ks_keyboard.scroll to no
        end
        if pk_is_bool(ks_keyboard.init) is no then
            set ks_keyboard.init to no
            set ks_keyboard.failed_closed to yes
        end
        if pk_is_bool(ks_keyboard.failed_closed) is no then
            set ks_keyboard.failed_closed to yes
        end
        if pk_is_bool(ks_keyboard.self_test) is no then
            set ks_keyboard.self_test to no
        end
        if pk_is_bool(ks_keyboard.interface_ok) is no then
            set ks_keyboard.interface_ok to no
        end
        if pk_is_bool(ks_keyboard.led_pending) is no then
            set ks_keyboard.led_pending to no
        end
        set ks_keyboard.config to pk_ensure_count(ks_keyboard.config)
        set ks_keyboard.leds to pk_ensure_count(ks_keyboard.leds)
        set ks_keyboard.init_reason to pk_ensure_text(ks_keyboard.init_reason)
        set ks_buffer_loss to 0
        if is_list(ks_keyboard.queue) is no then
            set ks_buffer_loss to pk_sat_add(ks_buffer_loss, pk_buffer_loss_count(ks_keyboard.queue))
            set ks_keyboard.queue to []
        end
        if is_list(ks_keyboard.events) is no then
            set ks_buffer_loss to pk_sat_add(ks_buffer_loss, pk_buffer_loss_count(ks_keyboard.events))
            set ks_keyboard.events to []
        end
        if is_list(ks_keyboard.inbox) is no then
            set ks_buffer_loss to pk_sat_add(ks_buffer_loss, pk_buffer_loss_count(ks_keyboard.inbox))
            set ks_keyboard.inbox to []
        end
        if ks_buffer_loss > 0 then
            set ks_keyboard.dropped to pk_sat_add(ks_keyboard.dropped, ks_buffer_loss)
            set ks_keyboard.overflow to pk_sat_add(ks_keyboard.overflow, ks_buffer_loss)
        end
        set ks_keyboard to pk_typed_sane(ks_keyboard)
        set ks_keyboard to pk_pressed_sane(ks_keyboard)
        if pk_is_bool(ks_keyboard.attested) is no then
            set ks_keyboard.attested to no
        end
        if pk_is_bool(ks_keyboard.bad_state) is no then
            if ks_keyboard.bad_state is nothing then
                set ks_keyboard.bad_state to no
            else
                set ks_keyboard.bad_state to yes
            end
        end
        if ks_keyboard.controller.bad_state is yes then
            set ks_keyboard.bad_state to yes
        end
        set ks_keyboard.attest_token to pk_ensure_count(ks_keyboard.attest_token)
        if pk_is_count(ks_keyboard.gate_fail_sig) is no then
            set ks_keyboard.gate_fail_sig to 0
        end
        set ks_keyboard.resyncs to pk_ensure_count(ks_keyboard.resyncs)
        set ks_keyboard.led_writes to pk_ensure_count(ks_keyboard.led_writes)
        set ks_keyboard.bytes to pk_ensure_count(ks_keyboard.bytes)
        set ks_keyboard.makes to pk_ensure_count(ks_keyboard.makes)
        set ks_keyboard.breaks to pk_ensure_count(ks_keyboard.breaks)
        set ks_keyboard.unknown to pk_ensure_count(ks_keyboard.unknown)
        set ks_keyboard.irqs to pk_ensure_count(ks_keyboard.irqs)
        set ks_keyboard.handled to pk_ensure_count(ks_keyboard.handled)
        set ks_keyboard.reads to pk_ensure_count(ks_keyboard.reads)
        set ks_keyboard.dropped to pk_ensure_count(ks_keyboard.dropped)
        set ks_keyboard.overflow to pk_ensure_count(ks_keyboard.overflow)
        if length(ks_keyboard.events) > PS2_EVENT_CAP then
            set ks_event_excess to length(ks_keyboard.events) - PS2_EVENT_CAP
            set ks_keyboard.events to pk_head_list(ks_keyboard.events, PS2_EVENT_CAP)
            set ks_keyboard.overflow to pk_sat_add(ks_keyboard.overflow, ks_event_excess)
        end
        if length(ks_keyboard.queue) > PS2_QUEUE_CAP then
            set ks_queue_excess to length(ks_keyboard.queue) - PS2_QUEUE_CAP
            set ks_queue_loss to pk_list_loss_count(ks_keyboard.queue, 0, ks_queue_excess)
            set ks_keyboard to pk_queue_drop_head(ks_keyboard, ks_queue_excess)
            set ks_keyboard.dropped to pk_sat_add(ks_keyboard.dropped, ks_queue_loss)
        end
        set ks_keyboard.queue_index to pk_clamped_index(ks_keyboard.queue_index, length(ks_keyboard.queue))
        if length(ks_keyboard.inbox) > PS2_KBD_INBOX_CAP then
            set ks_inbox_excess to length(ks_keyboard.inbox) - PS2_KBD_INBOX_CAP
            set ks_keyboard.inbox to pk_head_list(ks_keyboard.inbox, PS2_KBD_INBOX_CAP)
            set ks_keyboard to pk_note_byte_loss(ks_keyboard, ks_inbox_excess)
        end
        set ks_keyboard to pk_pause_sane(ks_keyboard)
        give back ks_keyboard
    end
    to pk_keyboard_queue_entries_sane(qs_keyboard)
        set qs_source to pk_ensure_list(qs_keyboard.queue)
        set qs_total to length(qs_source)
        set qs_cursor to pk_clamped_index(qs_keyboard.queue_index, qs_total)
        set qs_limit to qs_total
        if qs_limit > PS2_QUEUE_CAP then
            set qs_limit to PS2_QUEUE_CAP
            set qs_excess to qs_total - qs_limit
            set qs_excess_loss to pk_list_loss_count(qs_source, qs_limit, qs_total)
            set qs_keyboard.dropped to pk_sat_add(qs_keyboard.dropped, qs_excess_loss)
        end
        set qs_fixed to []
        set qs_new_cursor to 0
        set qs_cursor_set to no
        set qs_i to 0
        while qs_i < qs_limit
            if qs_i is qs_cursor and qs_cursor_set is no then
                set qs_new_cursor to length(qs_fixed)
                set qs_cursor_set to yes
            end
            set qs_entry to qs_source[qs_i]
            set qs_parts to []
            if is_text(qs_entry) is yes then
                if pk_queue_entry_clean(qs_entry) is yes then
                    set qs_parts to [qs_entry]
                else
                    set qs_norm to pk_queue_text_normalize(qs_entry, PS2_QUEUE_ENTRY_CAP)
                    set qs_parts to qs_norm.segments
                    if qs_norm.dropped > 0 then
                        set qs_keyboard.dropped to pk_sat_add(qs_keyboard.dropped, qs_norm.dropped)
                    end
                end
            else
                set qs_parts to [""]
                set qs_keyboard.dropped to pk_sat_add(qs_keyboard.dropped, 1)
            end
            set qs_j to 0
            while qs_j < length(qs_parts)
                if length(qs_fixed) < PS2_QUEUE_CAP then
                    set qs_fixed to push(qs_fixed, qs_parts[qs_j])
                else
                    set qs_keyboard.dropped to pk_sat_add(qs_keyboard.dropped, pk_text_loss_count(qs_parts[qs_j]))
                end
                set qs_j to qs_j + 1
            end
            set qs_i to qs_i + 1
        end
        if qs_cursor_set is no then
            set qs_new_cursor to length(qs_fixed)
        end
        set qs_keyboard.queue to qs_fixed
        set qs_keyboard.queue_index to pk_clamped_index(qs_new_cursor, length(qs_fixed))
        give back qs_keyboard
    end
    to pk_keyboard_sane(ks_keyboard)
        give back pk_keyboard_sane_core(ks_keyboard)
    end
    to pk_keyboard_sane_full(ks_keyboard)
        set ks_full to pk_keyboard_sane_core(ks_keyboard)
        set ks_full to pk_keyboard_tables_sane(ks_full)
        give back ks_full
    end
    to pk_keyboard_sane_no_tables(ks_keyboard)
        give back pk_keyboard_sane_core(ks_keyboard)
    end
    to keyboard_sane(ks_value)
        set ks_full to pk_keyboard_sane_full(ks_value)
        give back pk_keyboard_queue_entries_sane(ks_full)
    end
    to pk_list_has(li_items, li_value)
        if is_list(li_items) is no then
            give back no
        end
        set li_i to 0
        while li_i < length(li_items)
            if li_items[li_i] is li_value then
                give back yes
            end
            set li_i to li_i + 1
        end
        give back no
    end
    to pk_pressed_mark(pm_keyboard, pm_name, pm_down)
        set pm_pressed to pk_ensure_list(pm_keyboard.pressed)
        set pm_found to pk_list_has(pm_pressed, pm_name)
        if pm_down is yes then
            if pm_found is no and length(pm_pressed) < 128 then
                set pm_pressed to push(pm_pressed, pm_name)
            end
        else
            set pm_out to []
            set pm_i to 0
            while pm_i < length(pm_pressed)
                if pm_pressed[pm_i] is not pm_name then
                    set pm_out to push(pm_out, pm_pressed[pm_i])
                end
                set pm_i to pm_i + 1
            end
            set pm_pressed to pm_out
        end
        set pm_keyboard.pressed to pm_pressed
        give back pm_keyboard
    end
    to pk_resync_modifiers_core(rm_keyboard)
        set rm_keyboard.shift to no
        set rm_keyboard.ctrl to no
        set rm_keyboard.alt to no
        set rm_keyboard.left_shift to no
        set rm_keyboard.right_shift to no
        set rm_keyboard.left_ctrl to no
        set rm_keyboard.right_ctrl to no
        set rm_keyboard.left_alt to no
        set rm_keyboard.right_alt to no
        set rm_keyboard.extended to no
        set rm_keyboard.break_pending to no
        set rm_keyboard.pause_remaining to 0
        set rm_keyboard.pause_expected to []
        set rm_keyboard.pause_buffer to []
        set rm_keyboard.pause_seq to []
        set rm_keyboard.pressed to []
        give back rm_keyboard
    end
    to keyboard_resync_modifiers(rk_keyboard)
        set rk_keyboard to pk_keyboard_sane_no_tables(rk_keyboard)
        set rk_keyboard to pk_resync_modifiers_core(rk_keyboard)
        set rk_keyboard.resyncs to pk_sat_add(rk_keyboard.resyncs, 1)
        give back rk_keyboard
    end
    to pk_note_byte_loss(lb_keyboard, lb_count)
        set lb_keyboard.dropped to pk_sat_add(lb_keyboard.dropped, lb_count)
        if lb_count > 0 then
            set lb_keyboard to pk_resync_modifiers_core(lb_keyboard)
            set lb_keyboard.resyncs to pk_sat_add(lb_keyboard.resyncs, 1)
        end
        give back lb_keyboard
    end
    to keyboard_pressed_keys(pk_keyboard)
        set pk_keyboard to pk_keyboard_sane_no_tables(pk_keyboard)
        give back pk_keyboard.pressed
    end
    to pk_gate_token_fingerprint(gf_token)
        if pk_is_count(gf_token) is no then
            give back 0
        end
        give back floor(gf_token)
    end
    to pk_gate_sig(gs_keyboard)
        set gs_sig to 0
        if gs_keyboard.init is yes then
            set gs_sig to pk_sat_add(gs_sig, 1)
        end
        if gs_keyboard.bad_state is yes then
            set gs_sig to pk_sat_add(gs_sig, 2)
        end
        if gs_keyboard.failed_closed is yes then
            set gs_sig to pk_sat_add(gs_sig, 4)
        end
        if gs_keyboard.set_error is yes then
            set gs_sig to pk_sat_add(gs_sig, 8)
        end
        if gs_keyboard.attested is yes then
            set gs_sig to pk_sat_add(gs_sig, 16)
        end
        if gs_keyboard.self_test is yes then
            set gs_sig to pk_sat_add(gs_sig, 32)
        end
        if gs_keyboard.interface_ok is yes then
            set gs_sig to pk_sat_add(gs_sig, 64)
        end
        if gs_keyboard.init_reason is "ok" then
            set gs_sig to pk_sat_add(gs_sig, 128)
        end
        if gs_keyboard.controller.irq_enabled is yes then
            set gs_sig to pk_sat_add(gs_sig, 256)
        end
        if gs_keyboard.controller.keyboard_enabled is yes then
            set gs_sig to pk_sat_add(gs_sig, 512)
        end
        set gs_field to pk_gate_token_fingerprint(gs_keyboard.attest_token) % 4294967291
        set gs_sig to (gs_sig * 65537 + gs_field) % 4294967291
        set gs_field to pk_gate_token_fingerprint(gs_keyboard.controller.self_test_token) % 4294967291
        set gs_sig to (gs_sig * 65537 + gs_field) % 4294967291
        set gs_field to pk_ensure_count(gs_keyboard.controller.self_test_seq) % 4294967291
        set gs_sig to (gs_sig * 65537 + gs_field) % 4294967291
        set gs_field to pk_ensure_count(gs_keyboard.config) % 4294967291
        set gs_sig to (gs_sig * 65537 + gs_field) % 4294967291
        set gs_field to pk_ensure_count(gs_keyboard.controller.config) % 4294967291
        set gs_sig to (gs_sig * 65537 + gs_field) % 4294967291
        if gs_sig < 1 then
            set gs_sig to 1
        end
        give back gs_sig
    end
    to pk_gate_fail(gf_keyboard, gf_sig)
        if pk_is_count(gf_keyboard.gate_fail_sig) is no then
            set gf_keyboard.gate_fail_sig to 0
        end
        if gf_keyboard.gate_fail_sig is not gf_sig then
            set gf_keyboard.dropped to pk_sat_add(gf_keyboard.dropped, 1)
            set gf_keyboard.gate_fail_sig to gf_sig
        end
        give back gf_keyboard
    end
    to pk_keyboard_attest_gate(ag_keyboard)
        if pk_keyboard_shape(ag_keyboard) is no then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        if ag_keyboard.failed_closed is not no then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        if ag_keyboard.set_error is not no then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        if ag_keyboard.scancode_set is not 1 and ag_keyboard.scancode_set is not 2 then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        if ag_keyboard.bad_state is not no then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        if pk_controller_shape(ag_keyboard.controller) is no then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        if pk_controller_fast_ok(ag_keyboard.controller) is no then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        if ag_keyboard.controller.keyboard_enabled is no or ag_keyboard.controller.irq_enabled is no then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        if pk_keyboard_claims_init(ag_keyboard) is no then
            give back {ok: yes, keyboard: ag_keyboard, dropped: 0, applied: no}
        end
        set ag_gate to keyboard_require_init(ag_keyboard)
        if ag_gate.ok is no then
            give back {ok: no, keyboard: ag_gate.keyboard, dropped: ag_gate.dropped, applied: yes}
        end
        give back {ok: yes, keyboard: ag_gate.keyboard, dropped: ag_gate.dropped, applied: yes}
    end
    to pk_keyboard_claims_init(ci_keyboard)
        if pk_keyboard_shape(ci_keyboard) is no then
            give back yes
        end
        if pk_is_bool(ci_keyboard.init) is no then
            if ci_keyboard.init is not nothing then
                give back yes
            end
        else
            if ci_keyboard.init is yes then
                give back yes
            end
        end
        if pk_is_bool(ci_keyboard.attested) is no then
            if ci_keyboard.attested is not nothing then
                give back yes
            end
        else
            if ci_keyboard.attested is yes then
                give back yes
            end
        end
        if pk_is_bool(ci_keyboard.failed_closed) is no then
            give back yes
        end
        if pk_is_bool(ci_keyboard.self_test) is no then
            if ci_keyboard.self_test is not nothing then
                give back yes
            end
        else
            if ci_keyboard.self_test is yes then
                give back yes
            end
        end
        if pk_is_bool(ci_keyboard.interface_ok) is no then
            if ci_keyboard.interface_ok is not nothing then
                give back yes
            end
        else
            if ci_keyboard.interface_ok is yes then
                give back yes
            end
        end
        if is_text(ci_keyboard.init_reason) is no then
            if ci_keyboard.init_reason is not nothing then
                give back yes
            end
        else
            if ci_keyboard.init_reason is not "" then
                give back yes
            end
        end
        if pk_is_count(ci_keyboard.attest_token) is no then
            if ci_keyboard.attest_token is not nothing then
                give back yes
            end
        else
            if ci_keyboard.attest_token > 0 then
                give back yes
            end
        end
        give back no
    end
    to keyboard_require_init(ri_keyboard)
        set ri_keyboard to pk_keyboard_sane(ri_keyboard)
        set ri_before to ri_keyboard.dropped
        set ri_sig to pk_gate_sig(ri_keyboard)
        if ri_keyboard.init is no or ri_keyboard.bad_state is yes then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            set ri_keyboard.gate_fail_sig to ri_sig
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if ri_keyboard.failed_closed is yes or ri_keyboard.set_error is yes then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if ri_keyboard.attested is no or ri_keyboard.self_test is no or ri_keyboard.interface_ok is no then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if ri_keyboard.init_reason is not "ok" then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if pk_is_count(ri_keyboard.attest_token) is no or pk_count_eq_ct(ri_keyboard.attest_token, ri_keyboard.controller.self_test_token) is no then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if ri_keyboard.controller.self_test_seq is 0 then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if pk_count_eq_ct(ri_keyboard.attest_token, pk_self_test_token(ri_keyboard.controller.self_test_seq)) is no then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if pk_controller_attested(ri_keyboard.controller) is no then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if ri_keyboard.controller.irq_enabled is no or ri_keyboard.controller.keyboard_enabled is no then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if pk_bit_value(ri_keyboard.controller.config, 0) is not 1 or pk_bit_value(ri_keyboard.controller.config, 4) is not 0 then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        if ri_keyboard.config is not ri_keyboard.controller.config then
            set ri_keyboard to pk_gate_fail(ri_keyboard, ri_sig)
            give back {ok: no, keyboard: ri_keyboard, reason: "bad_state", dropped: ri_keyboard.dropped - ri_before}
        end
        set ri_keyboard.gate_fail_sig to 0
        set ri_delta to ri_keyboard.dropped - ri_before
        if ri_delta < 0 then
            set ri_delta to 0
        end
        give back {ok: yes, keyboard: ri_keyboard, reason: "ok", dropped: ri_delta}
    end
    to pk_mutation_gate(mg_keyboard)
        if pk_keyboard_shape(mg_keyboard) is no then
            set mg_bad to keyboard_new()
            set mg_bad.bad_state to yes
            set mg_bad.failed_closed to yes
            set mg_bad.dropped to 1
            give back {ok: no, keyboard: mg_bad, reason: "bad_state", dropped: 1}
        end
        set mg_kb to mg_keyboard
        set mg_bad_state to no
        if pk_is_bool(mg_kb.bad_state) is yes then
            if mg_kb.bad_state is yes then
                set mg_bad_state to yes
            end
        else
            if mg_kb.bad_state is not nothing then
                set mg_bad_state to yes
            end
        end
        if mg_bad_state is yes then
            set mg_kb.dropped to pk_sat_add(pk_ensure_count(mg_kb.dropped), 1)
            give back {ok: no, keyboard: mg_kb, reason: "bad_state", dropped: 1}
        end
        set mg_closed to no
        if pk_is_bool(mg_kb.failed_closed) is no then
            set mg_closed to yes
        else
            if mg_kb.failed_closed is yes then
                set mg_closed to yes
            end
        end
        if mg_closed is yes then
            set mg_kb.dropped to pk_sat_add(pk_ensure_count(mg_kb.dropped), 1)
            give back {ok: no, keyboard: mg_kb, reason: "fail_closed", dropped: 1}
        end
        set mg_bad_set to no
        if mg_kb.scancode_set is not 1 and mg_kb.scancode_set is not 2 then
            set mg_bad_set to yes
        end
        if pk_is_bool(mg_kb.set_error) is no then
            set mg_bad_set to yes
        else
            if mg_kb.set_error is yes then
                set mg_bad_set to yes
            end
        end
        if mg_bad_set is yes then
            set mg_kb.dropped to pk_sat_add(pk_ensure_count(mg_kb.dropped), 1)
            give back {ok: no, keyboard: mg_kb, reason: "bad_scancode_set", dropped: 1}
        end
        set mg_gate to pk_keyboard_attest_gate(mg_kb)
        if mg_gate.ok is no then
            give back {ok: no, keyboard: mg_gate.keyboard, reason: "bad_state", dropped: mg_gate.dropped}
        end
        give back {ok: yes, keyboard: mg_gate.keyboard, reason: "ok", dropped: 0}
    end
    to pk_typed_append(ta_keyboard, ta_add)
        set ta_gate to pk_mutation_gate(ta_keyboard)
        set ta_keyboard to ta_gate.keyboard
        if ta_gate.ok is no then
            give back ta_keyboard
        end
        set ta_keyboard to pk_typed_sane(ta_keyboard)
        set ta_clean to pk_ensure_text(ta_add)
        set ta_add_scrub to pk_scrub_text(ta_clean, PS2_TYPED_CAP)
        set ta_clean to ta_add_scrub.text
        if ta_add_scrub.dropped > 0 then
            set ta_keyboard.dropped to pk_sat_add(ta_keyboard.dropped, ta_add_scrub.dropped)
        end
        set ta_typed to ta_keyboard.typed
        set ta_chars to ta_keyboard.typed_chars
        set ta_bytes to ta_keyboard.typed_bytes
        set ta_ascii to ta_keyboard.typed_ascii
        set ta_room to PS2_TYPED_CAP - ta_bytes
        if ta_room < 0 then
            set ta_room to 0
        end
        set ta_capped to pk_cap_text_bytes(ta_clean, ta_room)
        set ta_clipped to length(ta_clean) - length(ta_capped)
        if ta_clipped > 0 then
            set ta_keyboard.overflow to pk_sat_add(ta_keyboard.overflow, ta_clipped)
        end
        set ta_add_chars to length(ta_capped)
        set ta_add_bytes to length(bytes_from_text(ta_capped))
        set ta_add_ascii to no
        if ta_add_bytes is ta_add_chars then
            set ta_add_ascii to yes
        end
        set ta_result to ta_typed + ta_capped
        set ta_result_chars to ta_chars + ta_add_chars
        set ta_result_bytes to ta_bytes + ta_add_bytes
        set ta_result_ascii to no
        if ta_ascii is yes and ta_add_ascii is yes then
            set ta_result_ascii to yes
        end
        set ta_keyboard.typed to ta_result
        set ta_keyboard.typed_chars to ta_result_chars
        set ta_keyboard.typed_bytes to ta_result_bytes
        set ta_keyboard.typed_ascii to ta_result_ascii
        set ta_keyboard.typed_verified to ta_result
        set ta_keyboard.typed_verified_bytes to ta_result_bytes
        set ta_keyboard.typed_verified_ascii to ta_result_ascii
        give back ta_keyboard
    end
    to pk_queue_admit(qa_keyboard, qa_text)
        set qa_gate to pk_mutation_gate(qa_keyboard)
        set qa_keyboard to qa_gate.keyboard
        if qa_gate.ok is no then
            give back {ok: no, keyboard: qa_keyboard, evicted: no, dropped: qa_gate.dropped, reason: qa_gate.reason}
        end
        set qa_keyboard.dropped to pk_ensure_count(qa_keyboard.dropped)
        set qa_drop_before to qa_keyboard.dropped
        set qa_keyboard.queue to pk_ensure_list(qa_keyboard.queue)
        if length(qa_keyboard.queue) > PS2_QUEUE_CAP then
            set qa_over to length(qa_keyboard.queue) - PS2_QUEUE_CAP
            set qa_head_loss to pk_list_loss_count(qa_keyboard.queue, 0, qa_over)
            set qa_keyboard to pk_queue_drop_head(qa_keyboard, qa_over)
            set qa_keyboard.dropped to pk_sat_add(qa_keyboard.dropped, qa_head_loss)
        end
        set qa_norm to pk_queue_text_normalize(qa_text, PS2_QUEUE_ENTRY_CAP)
        set qa_keyboard to pk_queue_compact(qa_keyboard)
        if qa_norm.dropped > 0 then
            set qa_keyboard.dropped to pk_sat_add(qa_keyboard.dropped, qa_norm.dropped)
        end
        set qa_segments to qa_norm.segments
        if length(qa_segments) < 1 then
            set qa_segments to [""]
        end
        set qa_overflowed to no
        set qa_seg_i to 0
        while qa_seg_i < length(qa_segments)
            set qa_seg to qa_segments[qa_seg_i]
            if length(qa_keyboard.queue) < PS2_QUEUE_CAP then
                set qa_keyboard.queue to push(qa_keyboard.queue, qa_seg)
            else
                set qa_seg_loss to pk_text_loss_count(qa_seg)
                set qa_keyboard.dropped to pk_sat_add(qa_keyboard.dropped, qa_seg_loss)
                set qa_keyboard.overflow to pk_sat_add(qa_keyboard.overflow, qa_seg_loss)
                set qa_overflowed to yes
            end
            set qa_seg_i to qa_seg_i + 1
        end
        set qa_drop_delta to qa_keyboard.dropped - qa_drop_before
        if qa_drop_delta < 0 then
            set qa_drop_delta to 0
        end
        if qa_overflowed is yes then
            give back {ok: yes, keyboard: qa_keyboard, evicted: no, overflowed: yes, dropped: qa_drop_delta, reason: "overflow"}
        end
        give back {ok: yes, keyboard: qa_keyboard, evicted: no, overflowed: no, dropped: qa_drop_delta, reason: "ok"}
    end
    to keyboard_new_set(k13_set)
        set k13_keyboard to keyboard_new()
        if k13_set is 1 or k13_set is 2 then
            set k13_keyboard.scancode_set to k13_set
            set k13_keyboard.ok to yes
            set k13_keyboard.reason to "ok"
        else
            set k13_keyboard.set_error to yes
            set k13_keyboard.ok to no
            set k13_keyboard.reason to "bad_scancode_set"
        end
        give back k13_keyboard
    end
    to keyboard_new_set_checked(k13b_set)
        set k13b_keyboard to keyboard_new_set(k13b_set)
        if k13b_keyboard.set_error is yes then
            give back {ok: no, keyboard: k13b_keyboard, reason: "bad_scancode_set"}
        end
        give back {ok: yes, keyboard: k13b_keyboard, reason: "ok"}
    end
    to pk_set2_keypad_code(ca_code)
        if ca_code is 105 or ca_code is 107 or ca_code is 108 then
            give back yes
        end
        if ca_code is 112 or ca_code is 113 or ca_code is 114 then
            give back yes
        end
        if ca_code is 115 or ca_code is 116 or ca_code is 117 then
            give back yes
        end
        if ca_code is 122 or ca_code is 125 then
            give back yes
        end
        give back no
    end
    to pk_name_at(na_table, na_code)
        if is_list(na_table) is no then
            give back ""
        end
        if pk_is_count(na_code) is no then
            give back ""
        end
        if na_code >= length(na_table) or na_code >= 128 then
            give back ""
        end
        set na_index to floor(na_code)
        if is_text(na_table[na_index]) is no then
            give back ""
        end
        set na_fold to pk_text_fold_fullwidth(na_table[na_index])
        if pk_text_is_ascii(na_fold.text) is no then
            give back ""
        end
        set na_text to pk_cap_text(na_fold.text, PS2_QUEUE_ENTRY_CAP)
        if pk_name_entry_has_control(na_text) is yes then
            give back ""
        end
        give back na_text
    end
    to keyboard_name(k14_keyboard, k14_code, k14_extended)
        if pk_keyboard_shape(k14_keyboard) is no then
            set k14_keyboard to keyboard_new()
        end
        if pk_is_count(k14_code) is no then
            give back ""
        end
        if k14_code > 127 then
            give back ""
        end
        if k14_extended is yes then
            if k14_keyboard.scancode_set is 1 then
                give back pk_name_at(k14_keyboard.set1_ext_names, k14_code)
            end
            give back pk_name_at(k14_keyboard.set2_ext_names, k14_code)
        end
        if k14_keyboard.scancode_set is 1 then
            if k14_keyboard.num is no and k14_keyboard.num_explicit is yes then
                give back pk_name_at(k14_keyboard.set1_names, k14_code)
            end
            set k14_keypad to pk_name_at(k14_keyboard.set1_keypad_names, k14_code)
            if k14_keypad is not "" then
                give back k14_keypad
            end
            give back pk_name_at(k14_keyboard.set1_names, k14_code)
        end
        if k14_keyboard.num is no and k14_keyboard.num_explicit is yes then
            if pk_set2_keypad_code(k14_code) is yes then
                give back pk_name_at(k14_keyboard.set2_ext_names, k14_code)
            end
        end
        give back pk_name_at(k14_keyboard.set2_names, k14_code)
    end
    to keyboard_led_byte(k15_keyboard)
        set k15_keyboard to pk_keyboard_sane_no_tables(k15_keyboard)
        set k15_leds to 0
        if k15_keyboard.scroll is yes then
            set k15_leds to k15_leds + KBD_LED_SCROLL
        end
        if k15_keyboard.num is yes then
            set k15_leds to k15_leds + KBD_LED_NUM
        end
        if k15_keyboard.caps is yes then
            set k15_leds to k15_leds + KBD_LED_CAPS
        end
        give back k15_leds
    end
    to keyboard_sync_leds(k16_keyboard)
        set k16_keyboard to pk_keyboard_sane_no_tables(k16_keyboard)
        set k16_leds to keyboard_led_byte(k16_keyboard)
        set k16_ctrl to k16_keyboard.controller
        if pk_controller_desynced(k16_ctrl) is yes then
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        if k16_ctrl.pending is "set_leds" then
            if k16_ctrl.keyboard_enabled is no then
                set k16_keyboard.led_pending to yes
                give back k16_keyboard
            end
            set k16_finish to controller_write_data(k16_ctrl, k16_leds)
            set k16_ctrl to k16_finish.controller
            set k16_keyboard.controller to k16_ctrl
            if k16_finish.ok is yes and k16_ctrl.pending is "" then
                set k16_keyboard.leds to k16_leds
                set k16_keyboard.led_writes to pk_sat_add(k16_keyboard.led_writes, 1)
                set k16_keyboard.led_pending to no
            else
                set k16_keyboard.led_pending to yes
            end
            give back k16_keyboard
        end
        if k16_leds is k16_keyboard.leds then
            set k16_keyboard.led_pending to no
            give back k16_keyboard
        end
        set k16_ctrl to k16_keyboard.controller
        if k16_ctrl.pending is not "" then
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        if k16_ctrl.keyboard_enabled is no then
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        if controller_has_output(k16_ctrl) is yes then
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        set k16_cmd to controller_write_data(k16_ctrl, 237)
        set k16_ctrl to k16_cmd.controller
        if k16_cmd.ok is no or k16_ctrl.pending is not "set_leds" then
            set k16_keyboard.controller to k16_ctrl
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        set k16_led to controller_write_data(k16_ctrl, k16_leds)
        set k16_ctrl to k16_led.controller
        set k16_keyboard.controller to k16_ctrl
        if k16_led.ok is yes and k16_ctrl.pending is "" then
            set k16_keyboard.leds to k16_leds
            set k16_keyboard.led_writes to pk_sat_add(k16_keyboard.led_writes, 1)
            set k16_keyboard.led_pending to no
        else
            set k16_keyboard.led_pending to yes
        end
        give back k16_keyboard
    end
    to pk_decode_core_body(k17_keyboard, k17_raw)
        set k17_keyboard.events to pk_ensure_list(k17_keyboard.events)
        set k17_keyboard.queue to pk_ensure_list(k17_keyboard.queue)
        set k17_keyboard.inbox to pk_ensure_list(k17_keyboard.inbox)
        set k17_keyboard to pk_typed_sane(k17_keyboard)
        set k17_keyboard to pk_pressed_sane(k17_keyboard)
        set k17_keyboard.dropped to pk_ensure_count(k17_keyboard.dropped)
        set k17_keyboard.overflow to pk_ensure_count(k17_keyboard.overflow)
        set k17_keyboard.resyncs to pk_ensure_count(k17_keyboard.resyncs)
        if pk_is_byte(k17_raw) is no then
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, 1)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_byte"}
        end
        if length(k17_keyboard.events) > PS2_EVENT_CAP then
            set k17_core_event_excess to length(k17_keyboard.events) - PS2_EVENT_CAP
            set k17_keyboard.events to pk_head_list(k17_keyboard.events, PS2_EVENT_CAP)
            set k17_keyboard.overflow to pk_sat_add(k17_keyboard.overflow, k17_core_event_excess)
        end
        if length(k17_keyboard.queue) > PS2_QUEUE_CAP then
            set k17_core_queue_excess to length(k17_keyboard.queue) - PS2_QUEUE_CAP
            set k17_keyboard to pk_queue_drop_head(k17_keyboard, k17_core_queue_excess)
            set k17_keyboard.dropped to pk_sat_add(k17_keyboard.dropped, k17_core_queue_excess)
        end
        set k17_keyboard.queue_index to pk_clamped_index(k17_keyboard.queue_index, length(k17_keyboard.queue))
        if length(k17_keyboard.inbox) > PS2_KBD_INBOX_CAP then
            set k17_core_inbox_excess to length(k17_keyboard.inbox) - PS2_KBD_INBOX_CAP
            set k17_keyboard.inbox to pk_head_list(k17_keyboard.inbox, PS2_KBD_INBOX_CAP)
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, k17_core_inbox_excess)
        end
        if k17_keyboard.scancode_set is 1 then
            if k17_raw is PS2_PREFIX_EXTENDED_SET1 then
                set k17_keyboard.extended to yes
                give back {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "extended"}
            end
            set k17_pressed to yes
            set k17_code to k17_raw
            if k17_raw >= 128 then
                set k17_pressed to no
                set k17_code to k17_raw - 128
            end
        else
            if k17_raw is PS2_PREFIX_EXTENDED then
                set k17_keyboard.extended to yes
                give back {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "extended"}
            end
            if k17_raw is PS2_PREFIX_BREAK_SET2 then
                set k17_keyboard.break_pending to yes
                give back {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "break"}
            end
            set k17_pressed to yes
            if k17_keyboard.break_pending is yes then
                set k17_pressed to no
            end
            set k17_code to k17_raw
        end
        set k17_ext to k17_keyboard.extended
        set k17_keyboard.extended to no
        set k17_keyboard.break_pending to no
        if k17_keyboard.scancode_set is 2 and k17_ext is yes and k17_code is 18 then
            set k17_keyboard.bytes to pk_sat_add(k17_keyboard.bytes, 1)
            if k17_pressed is yes then
                set k17_keyboard.makes to pk_sat_add(k17_keyboard.makes, 1)
            else
                set k17_keyboard.breaks to pk_sat_add(k17_keyboard.breaks, 1)
            end
            give back {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "print_screen_prefix"}
        end
        set k17_name to keyboard_name(k17_keyboard, k17_code, k17_ext)
        if k17_name is "" then
            set k17_name to "unknown"
            set k17_keyboard.unknown to pk_sat_add(k17_keyboard.unknown, 1)
        end
        if k17_pressed is yes then
            set k17_keyboard.makes to pk_sat_add(k17_keyboard.makes, 1)
        else
            set k17_keyboard.breaks to pk_sat_add(k17_keyboard.breaks, 1)
        end
        set k17_keyboard.bytes to pk_sat_add(k17_keyboard.bytes, 1)
        set k17_was_down to no
        if k17_pressed is yes then
            set k17_was_down to pk_list_has(pk_ensure_list(k17_keyboard.pressed), k17_name)
        end
        set k17_keyboard to pk_pressed_mark(k17_keyboard, k17_name, k17_pressed)
        if k17_name is "left_shift" then
            set k17_keyboard.left_shift to k17_pressed
        end
        if k17_name is "right_shift" then
            set k17_keyboard.right_shift to k17_pressed
        end
        if k17_name is "left_ctrl" then
            set k17_keyboard.left_ctrl to k17_pressed
        end
        if k17_name is "right_ctrl" then
            set k17_keyboard.right_ctrl to k17_pressed
        end
        if k17_name is "left_alt" then
            set k17_keyboard.left_alt to k17_pressed
        end
        if k17_name is "right_alt" then
            set k17_keyboard.right_alt to k17_pressed
        end
        if k17_keyboard.left_shift is yes or k17_keyboard.right_shift is yes then
            set k17_keyboard.shift to yes
        else
            set k17_keyboard.shift to no
        end
        if k17_keyboard.left_ctrl is yes or k17_keyboard.right_ctrl is yes then
            set k17_keyboard.ctrl to yes
        else
            set k17_keyboard.ctrl to no
        end
        if k17_keyboard.left_alt is yes or k17_keyboard.right_alt is yes then
            set k17_keyboard.alt to yes
        else
            set k17_keyboard.alt to no
        end
        if k17_name is "caps_lock" and k17_pressed is yes and k17_was_down is no then
            set k17_keyboard.caps to not k17_keyboard.caps
            set k17_keyboard to keyboard_sync_leds(k17_keyboard)
        end
        if k17_name is "num_lock" and k17_pressed is yes and k17_was_down is no then
            set k17_keyboard.num to not k17_keyboard.num
            set k17_keyboard.num_explicit to yes
            set k17_keyboard to keyboard_sync_leds(k17_keyboard)
        end
        if k17_name is "scroll_lock" and k17_pressed is yes and k17_was_down is no then
            set k17_keyboard.scroll to not k17_keyboard.scroll
            set k17_keyboard to keyboard_sync_leds(k17_keyboard)
        end
        set k17_text to ""
        if k17_pressed is yes then
            set k17_base to pk_base_char(k17_name)
            if k17_base is not "" and k17_keyboard.ctrl is no and k17_keyboard.alt is no then
                set k17_shifted to k17_keyboard.shift
                if k17_keyboard.caps is yes and pk_is_letter_name(k17_name) is yes then
                    set k17_shifted to not k17_shifted
                end
                if k17_shifted is yes then
                    set k17_shifted_text to pk_shift_char(k17_name)
                    if k17_shifted_text is "" then
                        set k17_text to uppercase(k17_base)
                    else
                        set k17_text to k17_shifted_text
                    end
                else
                    set k17_text to k17_base
                end
            end
        end
        set k17_event to {code: k17_code, raw: k17_raw, name: k17_name, scan_set: k17_keyboard.scancode_set, pressed: k17_pressed, extended: k17_ext, shift: k17_keyboard.shift, ctrl: k17_keyboard.ctrl, alt: k17_keyboard.alt, caps: k17_keyboard.caps, text: k17_text}
        if length(k17_keyboard.events) < PS2_EVENT_CAP then
            set k17_keyboard.events to push(k17_keyboard.events, k17_event)
        else
            set k17_keyboard.overflow to pk_sat_add(k17_keyboard.overflow, 1)
        end
        set k17_keyboard.last_event to k17_event
        if k17_text is not "" then
            set k17_qtext to pk_cap_text(k17_text, PS2_QUEUE_ENTRY_CAP)
            if length(k17_keyboard.queue) >= PS2_QUEUE_CAP then
                set k17_keyboard to pk_queue_compact(k17_keyboard)
            end
            if length(k17_keyboard.queue) < PS2_QUEUE_CAP then
                set k17_keyboard.queue to push(k17_keyboard.queue, k17_qtext)
            else
                set k17_keyboard.dropped to pk_sat_add(k17_keyboard.dropped, 1)
                set k17_keyboard.overflow to pk_sat_add(k17_keyboard.overflow, 1)
            end
            if k17_keyboard.typed_bytes < PS2_TYPED_CAP then
                set k17_keyboard to pk_typed_append(k17_keyboard, k17_text)
            else
                set k17_typed_lost to length(k17_text)
                if k17_typed_lost < 1 then
                    set k17_typed_lost to 1
                end
                set k17_keyboard.overflow to pk_sat_add(k17_keyboard.overflow, k17_typed_lost)
            end
        end
        give back {ok: yes, keyboard: k17_keyboard, event: k17_event, text: k17_text, reason: "ok"}
    end
    to pk_decode_core(k17_keyboard, k17_raw)
        give back pk_decode_core_body(k17_keyboard, k17_raw)
    end
    to pk_decode_clear_pause(k17_keyboard)
        set k17_keyboard.pause_remaining to 0
        set k17_keyboard.pause_expected to []
        set k17_keyboard.pause_buffer to []
        set k17_keyboard.pause_seq to []
        give back k17_keyboard
    end
    to pk_decode_replay(k17_keyboard, k17_bytes)
        set k17_events to []
        set k17_replay_text to ""
        set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "ok"}
        set k17_pending to pk_ensure_list(k17_bytes)
        set k17_keyboard to pk_pause_sane(k17_keyboard)
        set k17_keyboard.dropped to pk_ensure_count(k17_keyboard.dropped)
        set k17_keyboard.overflow to pk_ensure_count(k17_keyboard.overflow)
        set k17_keyboard.resyncs to pk_ensure_count(k17_keyboard.resyncs)
        if length(k17_pending) > PS2_REPLAY_CAP then
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, length(k17_pending))
            set k17_keyboard to pk_decode_clear_pause(k17_keyboard)
            set k17_keyboard.extended to no
            set k17_keyboard.break_pending to no
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: "replay_cap"}
        end
        set k17_precheck to 0
        set k17_bad_input to no
        while k17_precheck < length(k17_pending)
            if pk_is_byte(k17_pending[k17_precheck]) is no then
                set k17_bad_input to yes
                set k17_precheck to length(k17_pending)
            else
                set k17_precheck to k17_precheck + 1
            end
        end
        if k17_bad_input is yes then
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, length(k17_pending))
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: "bad_byte"}
        end
        set k17_pending_index to 0
        set k17_replay to []
        set k17_replay_index to 0
        set k17_steps to 0
        set k17_aborted to no
        set k17_step_cap to length(k17_pending) + PS2_PAUSE_CAP * PS2_PAUSE_CAP + 64
        while k17_pending_index < length(k17_pending) or k17_replay_index < length(k17_replay)
            set k17_steps to k17_steps + 1
            if k17_steps > k17_step_cap then
                set k17_discard to length(k17_pending) - k17_pending_index + length(k17_replay) - k17_replay_index
                if k17_discard < 1 then
                    set k17_discard to 1
                end
                set k17_keyboard to pk_note_byte_loss(k17_keyboard, k17_discard)
                set k17_keyboard to pk_decode_clear_pause(k17_keyboard)
                set k17_keyboard.extended to no
                set k17_keyboard.break_pending to no
                set k17_aborted to yes
                set k17_last to {ok: no, keyboard: k17_keyboard, event: nothing, events: k17_events, text: k17_replay_text, reason: "replay_cap", truncated: yes, dropped: k17_discard}
                set k17_pending_index to length(k17_pending)
                set k17_replay_index to length(k17_replay)
            else
                set k17_raw to 0
                if k17_replay_index < length(k17_replay) then
                    set k17_raw to k17_replay[k17_replay_index]
                    set k17_replay_index to k17_replay_index + 1
                else
                    set k17_raw to k17_pending[k17_pending_index]
                    set k17_pending_index to k17_pending_index + 1
                end
                if k17_keyboard.pause_remaining > 0 then
                    set k17_keyboard.pause_buffer to pk_ensure_list(k17_keyboard.pause_buffer)
                    set k17_matched to no
                    if length(k17_keyboard.pause_expected) > 0 then
                        if k17_raw is k17_keyboard.pause_expected[0] then
                            set k17_pop to pk_pop(k17_keyboard.pause_expected)
                            set k17_keyboard.pause_expected to k17_pop.items
                            set k17_keyboard.pause_buffer to push(k17_keyboard.pause_buffer, k17_raw)
                            set k17_keyboard.pause_remaining to k17_keyboard.pause_remaining - 1
                            set k17_matched to yes
                            if k17_keyboard.pause_remaining is 0 then
                                set k17_keyboard to pk_decode_clear_pause(k17_keyboard)
                                set k17_keyboard.extended to no
                                set k17_keyboard.break_pending to no
                            end
                            set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "skipped"}
                        end
                    end
                    if k17_matched is no then
                        set k17_new_replay to pk_ensure_list(k17_keyboard.pause_buffer)
                        set k17_new_replay to push(k17_new_replay, k17_raw)
                        set k17_tail_i to k17_replay_index
                        while k17_tail_i < length(k17_replay)
                            set k17_new_replay to push(k17_new_replay, k17_replay[k17_tail_i])
                            set k17_tail_i to k17_tail_i + 1
                        end
                        if length(k17_new_replay) > PS2_REPLAY_BUF_CAP then
                            set k17_drop_replay to length(k17_new_replay) - PS2_REPLAY_BUF_CAP
                            set k17_new_replay to pk_head_list(k17_new_replay, PS2_REPLAY_BUF_CAP)
                            set k17_keyboard to pk_note_byte_loss(k17_keyboard, k17_drop_replay)
                        end
                        set k17_replay to k17_new_replay
                        set k17_replay_index to 0
                        set k17_keyboard to pk_decode_clear_pause(k17_keyboard)
                        set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "replay"}
                    end
                else
                    if k17_raw is PS2_PREFIX_PAUSE then
                        set k17_keyboard.pause_buffer to []
                        set k17_pause_seq to pk_pause_sequence(k17_keyboard.scancode_set)
                        set k17_keyboard.pause_expected to k17_pause_seq
                        set k17_keyboard.pause_seq to k17_pause_seq
                        set k17_keyboard.pause_remaining to length(k17_pause_seq)
                        set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "pause"}
                    else
                        set k17_last to pk_decode_core_body(k17_keyboard, k17_raw)
                        set k17_keyboard to k17_last.keyboard
                        set k17_replay_text to pk_cap_text(k17_replay_text + pk_ensure_text(k17_last.text), PS2_TYPED_CAP)
                        if k17_last.ok is yes and k17_last.event is not nothing then
                            set k17_events to push(k17_events, k17_last.event)
                        end
                    end
                end
            end
        end
        if k17_aborted is yes then
            if length(k17_events) > 0 then
                set k17_last.event to k17_events[length(k17_events) - 1]
            end
            set k17_last.keyboard to k17_keyboard
            set k17_last.events to k17_events
            set k17_last.text to k17_replay_text
            give back k17_last
        end
        set k17_event to nothing
        if length(k17_events) > 0 then
            set k17_event to k17_events[length(k17_events) - 1]
        end
        set k17_last.event to k17_event
        set k17_last.keyboard to k17_keyboard
        set k17_last.events to k17_events
        set k17_last.text to k17_replay_text
        give back k17_last
    end
    to keyboard_decode(k17_keyboard, k17_byte)
        if pk_keyboard_shape(k17_keyboard) is no then
            set k17_bad_kbd to keyboard_new()
            set k17_bad_kbd.bad_state to yes
            set k17_bad_kbd to pk_note_byte_loss(k17_bad_kbd, 1)
            give back {ok: no, keyboard: k17_bad_kbd, event: nothing, text: "", reason: "bad_state"}
        end
        set k17_init_gate to pk_keyboard_attest_gate(k17_keyboard)
        if k17_init_gate.ok is no then
            give back {ok: no, keyboard: k17_init_gate.keyboard, event: nothing, text: "", reason: "bad_state"}
        end
        set k17_keyboard to k17_init_gate.keyboard
        if k17_keyboard.bad_state is not yes and k17_keyboard.bad_state is not no then
            if k17_keyboard.bad_state is nothing then
                set k17_keyboard.bad_state to no
            else
                set k17_keyboard.bad_state to yes
            end
        end
        if k17_keyboard.bad_state is yes then
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, 1)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_state"}
        end
        if k17_keyboard.left_shift is yes or k17_keyboard.right_shift is yes then
            set k17_keyboard.shift to yes
        else
            set k17_keyboard.shift to no
        end
        if k17_keyboard.left_ctrl is yes or k17_keyboard.right_ctrl is yes then
            set k17_keyboard.ctrl to yes
        else
            set k17_keyboard.ctrl to no
        end
        if k17_keyboard.left_alt is yes or k17_keyboard.right_alt is yes then
            set k17_keyboard.alt to yes
        else
            set k17_keyboard.alt to no
        end
        set k17_pre_desync to no
        if pk_controller_shape(k17_keyboard.controller) is yes then
            if pk_controller_desynced(k17_keyboard.controller) is yes then
                set k17_pre_desync to yes
            end
        end
        if k17_pre_desync is yes then
            set k17_keyboard to pk_keyboard_sane(k17_keyboard)
            set k17_keyboard.failed_closed to yes
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, 1)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_controller_state"}
        end
        set k17_fast to yes
        if k17_keyboard.scancode_set is not 2 then
            set k17_fast to no
        end
        if k17_keyboard.set_error is not no then
            set k17_fast to no
        end
        if k17_keyboard.failed_closed is not no then
            set k17_fast to no
        end
        if k17_keyboard.extended is not no then
            set k17_fast to no
        end
        if k17_keyboard.break_pending is not no then
            set k17_fast to no
        end
        if k17_keyboard.shift is not no then
            set k17_fast to no
        end
        if k17_keyboard.ctrl is not no then
            set k17_fast to no
        end
        if k17_keyboard.alt is not no then
            set k17_fast to no
        end
        if k17_keyboard.left_shift is not no then
            set k17_fast to no
        end
        if k17_keyboard.right_shift is not no then
            set k17_fast to no
        end
        if k17_keyboard.left_ctrl is not no then
            set k17_fast to no
        end
        if k17_keyboard.right_ctrl is not no then
            set k17_fast to no
        end
        if k17_keyboard.left_alt is not no then
            set k17_fast to no
        end
        if k17_keyboard.right_alt is not no then
            set k17_fast to no
        end
        if k17_keyboard.caps is not no then
            set k17_fast to no
        end
        if k17_keyboard.num is not no then
            set k17_fast to no
        end
        if k17_keyboard.num_explicit is not no then
            set k17_fast to no
        end
        if k17_keyboard.scroll is not no then
            set k17_fast to no
        end
        if k17_keyboard.pause_remaining is not 0 then
            set k17_fast to no
        end
        if pk_is_bounded_int(k17_keyboard.queue_index, PS2_MASK_CAP) is no then
            set k17_fast to no
        end
        if is_list(k17_keyboard.pause_expected) is no then
            set k17_fast to no
        else
            if length(k17_keyboard.pause_expected) is not 0 then
                set k17_fast to no
            end
        end
        if is_list(k17_keyboard.pause_buffer) is no then
            set k17_fast to no
        else
            if length(k17_keyboard.pause_buffer) is not 0 then
                set k17_fast to no
            end
        end
        if is_list(k17_keyboard.pause_seq) is no then
            set k17_fast to no
        else
            if length(k17_keyboard.pause_seq) is not 0 then
                set k17_fast to no
            end
        end
        if is_list(k17_keyboard.queue) is no then
            set k17_fast to no
        else
            if length(k17_keyboard.queue) > PS2_QUEUE_CAP then
                set k17_fast to no
            else
                if k17_keyboard.queue_index > length(k17_keyboard.queue) then
                    set k17_fast to no
                end
            end
        end
        if is_list(k17_keyboard.events) is no then
            set k17_fast to no
        else
            if length(k17_keyboard.events) > PS2_EVENT_CAP then
                set k17_fast to no
            end
        end
        if is_list(k17_keyboard.inbox) is no then
            set k17_fast to no
        else
            if length(k17_keyboard.inbox) is not 0 then
                set k17_fast to no
            end
        end
        if pk_typed_fast_ok(k17_keyboard) is no then
            set k17_fast to no
        else
            if k17_keyboard.typed_ascii is not yes then
                set k17_fast to no
            end
        end
        if k17_fast is yes then
            if k17_keyboard.init is not yes and k17_keyboard.init is not no then
                set k17_fast to no
            end
            if k17_keyboard.self_test is not yes and k17_keyboard.self_test is not no then
                set k17_fast to no
            end
            if k17_keyboard.interface_ok is not yes and k17_keyboard.interface_ok is not no then
                set k17_fast to no
            end
            if k17_keyboard.led_pending is not yes and k17_keyboard.led_pending is not no then
                set k17_fast to no
            end
            if k17_keyboard.attested is not yes and k17_keyboard.attested is not no then
                set k17_fast to no
            end
            if is_text(k17_keyboard.init_reason) is no then
                set k17_fast to no
            end
            if pk_is_bounded_int(k17_keyboard.config, PS2_MASK_CAP) is no then
                set k17_fast to no
            end
            if pk_is_bounded_int(k17_keyboard.leds, PS2_MASK_CAP) is no then
                set k17_fast to no
            end
            if pk_is_bounded_int(k17_keyboard.led_writes, PS2_MASK_CAP) is no then
                set k17_fast to no
            end
            if pk_is_bounded_int(k17_keyboard.irqs, PS2_MASK_CAP) is no then
                set k17_fast to no
            end
            if pk_is_bounded_int(k17_keyboard.handled, PS2_MASK_CAP) is no then
                set k17_fast to no
            end
            if pk_is_bounded_int(k17_keyboard.reads, PS2_MASK_CAP) is no then
                set k17_fast to no
            end
            if pk_is_bounded_int(k17_keyboard.resyncs, PS2_MASK_CAP) is no then
                set k17_fast to no
            end
            if pk_is_bounded_int(k17_keyboard.attest_token, PS2_MASK_CAP) is no then
                set k17_fast to no
            end
        end
        if is_number(k17_keyboard.dropped) is no then
            set k17_fast to no
        else
            if k17_keyboard.dropped < 0 or k17_keyboard.dropped > PS2_MASK_CAP then
                set k17_fast to no
            else
                if floor(k17_keyboard.dropped) is not k17_keyboard.dropped then
                    set k17_fast to no
                end
            end
        end
        if is_number(k17_keyboard.unknown) is no then
            set k17_fast to no
        else
            if k17_keyboard.unknown < 0 or k17_keyboard.unknown > PS2_MASK_CAP then
                set k17_fast to no
            else
                if floor(k17_keyboard.unknown) is not k17_keyboard.unknown then
                    set k17_fast to no
                end
            end
        end
        if is_number(k17_keyboard.makes) is no then
            set k17_fast to no
        else
            if k17_keyboard.makes < 0 or k17_keyboard.makes > PS2_MASK_CAP then
                set k17_fast to no
            else
                if floor(k17_keyboard.makes) is not k17_keyboard.makes then
                    set k17_fast to no
                end
            end
        end
        if is_number(k17_keyboard.breaks) is no then
            set k17_fast to no
        else
            if k17_keyboard.breaks < 0 or k17_keyboard.breaks > PS2_MASK_CAP then
                set k17_fast to no
            else
                if floor(k17_keyboard.breaks) is not k17_keyboard.breaks then
                    set k17_fast to no
                end
            end
        end
        if is_number(k17_keyboard.bytes) is no then
            set k17_fast to no
        else
            if k17_keyboard.bytes < 0 or k17_keyboard.bytes > PS2_MASK_CAP then
                set k17_fast to no
            else
                if floor(k17_keyboard.bytes) is not k17_keyboard.bytes then
                    set k17_fast to no
                end
            end
        end
        if is_number(k17_keyboard.overflow) is no then
            set k17_fast to no
        else
            if k17_keyboard.overflow < 0 or k17_keyboard.overflow > PS2_MASK_CAP then
                set k17_fast to no
            else
                if floor(k17_keyboard.overflow) is not k17_keyboard.overflow then
                    set k17_fast to no
                end
            end
        end
        if pk_controller_fast_ok(k17_keyboard.controller) is no then
            set k17_fast to no
        end
        if pk_pressed_fast_ok(k17_keyboard.pressed) is no then
            set k17_fast to no
        end
        if is_number(k17_byte) is no then
            set k17_fast to no
        else
            if pk_is_nan(k17_byte) is yes then
                set k17_fast to no
            else
            if floor(k17_byte) is not k17_byte then
                set k17_fast to no
            else
                if k17_byte < 0 then
                    set k17_fast to no
                else
                    if k17_byte >= 128 then
                        set k17_fast to no
                    end
                end
            end
            end
        end
        if k17_fast is yes then
            if is_list(k17_keyboard.set2_names) is no then
                set k17_fast to no
            else
                if k17_byte >= length(k17_keyboard.set2_names) then
                    set k17_fast to no
                end
            end
        end
        if k17_fast is yes then
            set k17_raw to floor(k17_byte)
            set k17_name to k17_keyboard.set2_names[k17_raw]
            if is_text(k17_name) is no then
                set k17_fast to no
            else
                if length(k17_name) is not 1 then
                    set k17_fast to no
                else
                    set k17_nbytes to bytes_from_text(k17_name)
                    if length(k17_nbytes) is not 1 then
                        set k17_fast to no
                    else
                        set k17_nbyte0 to k17_nbytes[0]
                        if is_number(k17_nbyte0) is no then
                            set k17_fast to no
                        else
                            if pk_is_nan(k17_nbyte0) is yes then
                                set k17_fast to no
                            else
                                if floor(k17_nbyte0) is not k17_nbyte0 then
                                    set k17_fast to no
                                else
                                    if k17_nbyte0 < 32 or k17_nbyte0 > 126 then
                                        set k17_fast to no
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        if k17_fast is yes then
            set k17_event to {code: k17_raw, raw: k17_raw, name: k17_name, scan_set: 2, pressed: yes, extended: no, shift: no, ctrl: no, alt: no, caps: no, text: k17_name}
            if k17_keyboard.makes < PS2_MASK_CAP then
                set k17_keyboard.makes to k17_keyboard.makes + 1
            end
            if k17_keyboard.bytes < PS2_MASK_CAP then
                set k17_keyboard.bytes to k17_keyboard.bytes + 1
            end
            set k17_has_pressed to no
            set k17_pi to 0
            set k17_plen to length(k17_keyboard.pressed)
            while k17_pi < k17_plen
                if k17_keyboard.pressed[k17_pi] is k17_name then
                    set k17_has_pressed to yes
                    set k17_pi to k17_plen
                else
                    set k17_pi to k17_pi + 1
                end
            end
            if k17_has_pressed is no and k17_plen < 128 then
                set k17_keyboard.pressed to push(k17_keyboard.pressed, k17_name)
            end
            if length(k17_keyboard.events) < PS2_EVENT_CAP then
                set k17_keyboard.events to push(k17_keyboard.events, k17_event)
            else
                if k17_keyboard.overflow < PS2_MASK_CAP then
                    set k17_keyboard.overflow to k17_keyboard.overflow + 1
                end
            end
            set k17_keyboard.last_event to k17_event
            if length(k17_keyboard.queue) < PS2_QUEUE_CAP then
                set k17_keyboard.queue to push(k17_keyboard.queue, k17_name)
            else
                if k17_keyboard.queue_index > 0 then
                    set k17_compacted to pk_tail_list(k17_keyboard.queue, k17_keyboard.queue_index)
                    set k17_compacted to push(k17_compacted, k17_name)
                    set k17_keyboard.queue to k17_compacted
                    set k17_keyboard.queue_index to 0
                else
                    if k17_keyboard.dropped < PS2_MASK_CAP then
                        set k17_keyboard.dropped to k17_keyboard.dropped + 1
                    end
                    if k17_keyboard.overflow < PS2_MASK_CAP then
                        set k17_keyboard.overflow to k17_keyboard.overflow + 1
                    end
                end
            end
            if k17_keyboard.typed_bytes < PS2_TYPED_CAP then
                set k17_keyboard.typed to k17_keyboard.typed + k17_name
                if k17_keyboard.typed_chars < PS2_MASK_CAP then
                    set k17_keyboard.typed_chars to k17_keyboard.typed_chars + 1
                end
                set k17_keyboard.typed_bytes to k17_keyboard.typed_bytes + 1
                set k17_keyboard.typed_verified to k17_keyboard.typed
                set k17_keyboard.typed_verified_bytes to k17_keyboard.typed_bytes
                set k17_keyboard.typed_verified_ascii to yes
            else
                if k17_keyboard.overflow < PS2_MASK_CAP then
                    set k17_keyboard.overflow to k17_keyboard.overflow + 1
                end
            end
            give back {ok: yes, keyboard: k17_keyboard, event: k17_event, events: [k17_event], text: k17_name, reason: "ok"}
        end
        if k17_keyboard.scancode_set is not 1 and k17_keyboard.scancode_set is not 2 then
            set k17_keyboard.scancode_set to PS2_SCANCODE_SET
            set k17_keyboard.set_error to yes
        end
        if pk_is_bool(k17_keyboard.set_error) is no then
            set k17_keyboard.set_error to yes
        end
        if pk_is_bool(k17_keyboard.failed_closed) is no then
            set k17_keyboard.failed_closed to yes
        end
        if pk_is_bool(k17_keyboard.extended) is no then
            set k17_keyboard.extended to no
        end
        if pk_is_bool(k17_keyboard.break_pending) is no then
            set k17_keyboard.break_pending to no
        end
        if pk_is_bool(k17_keyboard.shift) is no then
            set k17_keyboard.shift to no
        end
        if pk_is_bool(k17_keyboard.ctrl) is no then
            set k17_keyboard.ctrl to no
        end
        if pk_is_bool(k17_keyboard.alt) is no then
            set k17_keyboard.alt to no
        end
        if pk_is_bool(k17_keyboard.left_shift) is no then
            set k17_keyboard.left_shift to no
        end
        if pk_is_bool(k17_keyboard.right_shift) is no then
            set k17_keyboard.right_shift to no
        end
        if pk_is_bool(k17_keyboard.left_ctrl) is no then
            set k17_keyboard.left_ctrl to no
        end
        if pk_is_bool(k17_keyboard.right_ctrl) is no then
            set k17_keyboard.right_ctrl to no
        end
        if pk_is_bool(k17_keyboard.left_alt) is no then
            set k17_keyboard.left_alt to no
        end
        if pk_is_bool(k17_keyboard.right_alt) is no then
            set k17_keyboard.right_alt to no
        end
        if pk_is_bool(k17_keyboard.caps) is no then
            set k17_keyboard.caps to no
        end
        if pk_is_bool(k17_keyboard.num) is no then
            set k17_keyboard.num to no
        end
        if pk_is_bool(k17_keyboard.num_explicit) is no then
            set k17_keyboard.num_explicit to no
        end
        if pk_is_bool(k17_keyboard.scroll) is no then
            set k17_keyboard.scroll to no
        end
        set k17_keyboard.dropped to pk_ensure_count(k17_keyboard.dropped)
        set k17_keyboard.unknown to pk_ensure_count(k17_keyboard.unknown)
        set k17_keyboard.makes to pk_ensure_count(k17_keyboard.makes)
        set k17_keyboard.breaks to pk_ensure_count(k17_keyboard.breaks)
        set k17_keyboard.bytes to pk_ensure_count(k17_keyboard.bytes)
        set k17_keyboard.overflow to pk_ensure_count(k17_keyboard.overflow)
        set k17_keyboard.resyncs to pk_ensure_count(k17_keyboard.resyncs)
        if pk_is_byte(k17_byte) is no then
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, 1)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_byte"}
        end
        if k17_keyboard.set_error is yes then
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, 1)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_scancode_set"}
        end
        if k17_keyboard.failed_closed is yes then
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, 1)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "fail_closed"}
        end
        if pk_controller_shape(k17_keyboard.controller) is no then
            set k17_keyboard.controller to controller_new()
        else
            if pk_controller_fast_ok(k17_keyboard.controller) is no then
                set k17_keyboard.controller to pk_ensure_controller(k17_keyboard.controller)
                if k17_keyboard.controller.bad_state is yes then
                    set k17_keyboard to pk_note_byte_loss(k17_keyboard, 1)
                    set k17_keyboard.bad_state to yes
                    give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_controller_state"}
                end
                if pk_controller_fast_ok(k17_keyboard.controller) is no then
                    set k17_ctrl_drop to controller_pending_output(k17_keyboard.controller)
                    set k17_resync to controller_resync(k17_keyboard.controller)
                    if k17_ctrl_drop > 0 then
                        set k17_resync.dropped to pk_sat_add(k17_resync.dropped, k17_ctrl_drop)
                    end
                    set k17_keyboard.controller to k17_resync
                end
            end
        end
        set k17_keyboard.queue to pk_ensure_list(k17_keyboard.queue)
        set k17_keyboard.events to pk_ensure_list(k17_keyboard.events)
        set k17_keyboard.inbox to pk_ensure_list(k17_keyboard.inbox)
        if length(k17_keyboard.queue) > PS2_QUEUE_CAP then
            set k17_keyboard to pk_keyboard_sane(k17_keyboard)
        end
        if length(k17_keyboard.events) > PS2_EVENT_CAP then
            set k17_event_excess to length(k17_keyboard.events) - PS2_EVENT_CAP
            set k17_keyboard.events to pk_head_list(k17_keyboard.events, PS2_EVENT_CAP)
            set k17_keyboard.overflow to pk_sat_add(k17_keyboard.overflow, k17_event_excess)
        end
        if length(k17_keyboard.inbox) > PS2_KBD_INBOX_CAP then
            set k17_inbox_excess to length(k17_keyboard.inbox) - PS2_KBD_INBOX_CAP
            set k17_keyboard.inbox to pk_head_list(k17_keyboard.inbox, PS2_KBD_INBOX_CAP)
            set k17_keyboard to pk_note_byte_loss(k17_keyboard, k17_inbox_excess)
        end
        set k17_keyboard.queue_index to pk_clamped_index(k17_keyboard.queue_index, length(k17_keyboard.queue))
        set k17_keyboard to pk_typed_sane(k17_keyboard)
        set k17_keyboard to pk_pressed_sane(k17_keyboard)
        set k17_keyboard to pk_pause_sane(k17_keyboard)
        set k17_raw to floor(k17_byte)
        give back pk_decode_replay(k17_keyboard, [k17_raw])
    end
    to pk_keyboard_deliver_sane(k18b_keyboard, k18b_byte)
        if pk_is_byte(k18b_byte) is no then
            set k18b_keyboard to pk_note_byte_loss(k18b_keyboard, 1)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: "bad_byte"}
        end
        set k18b_keyboard.controller to pk_ensure_controller(k18b_keyboard.controller)
        set k18b_ctrl to k18b_keyboard.controller
        if pk_controller_desynced(k18b_ctrl) is yes then
            set k18b_desync_drop to controller_pending_output(k18b_ctrl) + length(k18b_keyboard.inbox) + 1
            set k18b_ctrl.dropped to pk_sat_add(k18b_ctrl.dropped, k18b_desync_drop)
            set k18b_ctrl.overrun to yes
            set k18b_ctrl.out to []
            set k18b_ctrl.response_flags to []
            set k18b_ctrl.out_index to 0
            set k18b_ctrl.bat_pending to no
            set k18b_ctrl.pending to ""
            set k18b_ctrl.inbuf to 0
            set k18b_ctrl.last_was_command to no
            set k18b_ctrl to controller_note_irq(k18b_ctrl)
            set k18b_keyboard.controller to k18b_ctrl
            set k18b_keyboard.inbox to []
            set k18b_keyboard.failed_closed to yes
            set k18b_keyboard to pk_note_byte_loss(k18b_keyboard, k18b_desync_drop)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: "bad_controller_state"}
        end
        if k18b_ctrl.keyboard_enabled is no then
            set k18b_ctrl.dropped to pk_sat_add(k18b_ctrl.dropped, 1)
            set k18b_keyboard.controller to k18b_ctrl
            set k18b_keyboard to pk_note_byte_loss(k18b_keyboard, 1)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: "keyboard_disabled"}
        end
        if k18b_keyboard.set_error is yes then
            set k18b_ctrl.dropped to pk_sat_add(k18b_ctrl.dropped, 1)
            set k18b_keyboard.controller to k18b_ctrl
            set k18b_keyboard to pk_note_byte_loss(k18b_keyboard, 1)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: "bad_scancode_set"}
        end
        if k18b_keyboard.failed_closed is yes then
            set k18b_ctrl.dropped to pk_sat_add(k18b_ctrl.dropped, 1)
            set k18b_keyboard.controller to k18b_ctrl
            set k18b_keyboard to pk_note_byte_loss(k18b_keyboard, 1)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: "fail_closed"}
        end
        if k18b_keyboard.bad_state is yes or k18b_ctrl.bad_state is yes then
            set k18b_bad_drop to controller_pending_output(k18b_ctrl) + length(k18b_keyboard.inbox) + 1
            set k18b_ctrl.dropped to pk_sat_add(k18b_ctrl.dropped, k18b_bad_drop)
            set k18b_ctrl.out to []
            set k18b_ctrl.response_flags to []
            set k18b_ctrl.out_index to 0
            set k18b_ctrl.bat_pending to no
            set k18b_ctrl.pending to ""
            set k18b_ctrl.inbuf to 0
            set k18b_ctrl.last_was_command to no
            set k18b_ctrl to controller_note_irq(k18b_ctrl)
            set k18b_keyboard.controller to k18b_ctrl
            set k18b_keyboard.inbox to []
            set k18b_keyboard to pk_note_byte_loss(k18b_keyboard, k18b_bad_drop)
            set k18b_keyboard.bad_state to yes
            set k18b_reason to "bad_state"
            if k18b_ctrl.bad_state is yes then
                set k18b_reason to "bad_controller_state"
            end
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: k18b_reason}
        end
        if controller_has_output(k18b_ctrl) is yes then
            set k18b_keyboard.inbox to pk_ensure_list(k18b_keyboard.inbox)
            if length(k18b_keyboard.inbox) >= PS2_KBD_INBOX_CAP then
                set k18b_ctrl.overrun to yes
                set k18b_ctrl.dropped to pk_sat_add(k18b_ctrl.dropped, 1)
                set k18b_keyboard.controller to k18b_ctrl
                set k18b_keyboard to pk_note_byte_loss(k18b_keyboard, 1)
                give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: controller_irq_line(k18b_ctrl), reason: "overrun"}
            end
            set k18b_keyboard.inbox to push(k18b_keyboard.inbox, floor(k18b_byte))
            set k18b_irq to controller_irq_line(k18b_ctrl)
            give back {ok: yes, keyboard: k18b_keyboard, value: floor(k18b_byte), irq: k18b_irq, reason: "queued"}
        end
        set k18b_before to k18b_ctrl.irqs
        set k18b_received to controller_receive(k18b_ctrl, k18b_byte)
        set k18b_keyboard.controller to k18b_received.controller
        if k18b_received.ok is yes then
            set k18b_keyboard.irqs to pk_sat_add(k18b_keyboard.irqs, (k18b_received.controller.irqs - k18b_before))
        else
            set k18b_keyboard to pk_note_byte_loss(k18b_keyboard, 1)
        end
        give back {ok: k18b_received.ok, keyboard: k18b_keyboard, value: k18b_received.value, irq: k18b_received.irq, reason: k18b_received.reason}
    end
    to keyboard_raw_deliver(k18r_keyboard, k18r_byte)
        if pk_keyboard_shape(k18r_keyboard) is no then
            set k18r_bad_kbd to keyboard_new()
            set k18r_bad_kbd.bad_state to yes
            set k18r_bad_kbd to pk_note_byte_loss(k18r_bad_kbd, 1)
            give back {ok: no, keyboard: k18r_bad_kbd, value: 0, irq: 0, reason: "bad_state"}
        end
        set k18r_keyboard to pk_keyboard_sane_no_tables(k18r_keyboard)
        give back pk_keyboard_deliver_sane(k18r_keyboard, k18r_byte)
    end
    to keyboard_raw_send_byte(k19r_keyboard, k19r_byte)
        give back keyboard_raw_deliver(k19r_keyboard, k19r_byte)
    end
    to keyboard_raw_send_bytes(k20r_keyboard, k20r_bytes)
        set k20r_keyboard to pk_keyboard_sane(k20r_keyboard)
        set k20r_before_dropped to k20r_keyboard.dropped
        if is_list(k20r_bytes) is no then
            set k20r_keyboard.dropped to pk_sat_add(k20r_keyboard.dropped, 1)
            set k20r_bad_dropped to k20r_keyboard.dropped - k20r_before_dropped
            if k20r_bad_dropped < 0 then
                set k20r_bad_dropped to 0
            end
            give back {ok: no, keyboard: k20r_keyboard, sent: [], results: [], dropped: k20r_bad_dropped, irq: 0, reason: "bad_bytes"}
        end
        set k20r_sent to []
        set k20r_results to []
        set k20r_irq to 0
        set k20r_ok to yes
        set k20r_index to 0
        while k20r_index < length(k20r_bytes)
            if k20r_index >= PS2_KBD_SEND_CAP then
                set k20r_extra to length(k20r_bytes) - k20r_index
                set k20r_keyboard to pk_note_byte_loss(k20r_keyboard, k20r_extra)
                set k20r_ok to no
                set k20r_index to length(k20r_bytes)
            else
                set k20r_b to k20r_bytes[k20r_index]
                set k20r_r to pk_keyboard_deliver_sane(k20r_keyboard, k20r_b)
                set k20r_keyboard to k20r_r.keyboard
                if k20r_r.ok is yes then
                    set k20r_sent to push(k20r_sent, k20r_r.value)
                else
                    set k20r_ok to no
                end
                set k20r_results to push(k20r_results, {ok: k20r_r.ok, value: k20r_r.value, reason: k20r_r.reason})
                if k20r_r.irq is 1 then
                    set k20r_irq to 1
                end
                set k20r_index to k20r_index + 1
            end
        end
        set k20r_dropped to k20r_keyboard.dropped - k20r_before_dropped
        if k20r_dropped < 0 then
            set k20r_dropped to 0
        end
        set k20r_reason to "ok"
        if k20r_ok is no then
            set k20r_reason to "dropped"
        end
        give back {ok: k20r_ok, keyboard: k20r_keyboard, sent: k20r_sent, results: k20r_results, dropped: k20r_dropped, irq: k20r_irq, reason: k20r_reason}
    end
    to keyboard_deliver(k18b_keyboard, k18b_byte)
        if pk_keyboard_shape(k18b_keyboard) is no then
            set k18b_bad_kbd to keyboard_new()
            set k18b_bad_kbd.bad_state to yes
            set k18b_bad_kbd to pk_note_byte_loss(k18b_bad_kbd, 1)
            give back {ok: no, keyboard: k18b_bad_kbd, value: 0, irq: 0, reason: "bad_state"}
        end
        set k18b_init_gate to pk_keyboard_attest_gate(k18b_keyboard)
        if k18b_init_gate.ok is no then
            give back {ok: no, keyboard: k18b_init_gate.keyboard, value: 0, irq: 0, reason: "bad_state"}
        end
        set k18b_keyboard to k18b_init_gate.keyboard
        give back pk_keyboard_deliver_sane(pk_keyboard_sane(k18b_keyboard), k18b_byte)
    end
    to keyboard_send(k18_keyboard, k18_byte)
        give back keyboard_deliver(k18_keyboard, k18_byte)
    end
    to keyboard_send_byte(k19_keyboard, k19_byte)
        give back keyboard_send(k19_keyboard, k19_byte)
    end
    to keyboard_send_bytes(k20_keyboard, k20_bytes)
        if pk_keyboard_shape(k20_keyboard) is no then
            set k20_bad_kbd to keyboard_new()
            set k20_bad_kbd.bad_state to yes
            set k20_bad_kbd to pk_note_byte_loss(k20_bad_kbd, 1)
            give back {ok: no, keyboard: k20_bad_kbd, sent: [], results: [], dropped: 1, irq: 0, reason: "bad_state"}
        end
        set k20_init_gate to pk_keyboard_attest_gate(k20_keyboard)
        if k20_init_gate.ok is no then
            give back {ok: no, keyboard: k20_init_gate.keyboard, sent: [], results: [], dropped: k20_init_gate.dropped, irq: 0, reason: "bad_state"}
        end
        set k20_keyboard to k20_init_gate.keyboard
        set k20_keyboard to pk_keyboard_sane(k20_keyboard)
        set k20_before_dropped to k20_keyboard.dropped
        if is_list(k20_bytes) is no then
            set k20_keyboard.dropped to pk_sat_add(k20_keyboard.dropped, 1)
            set k20_bad_dropped to k20_keyboard.dropped - k20_before_dropped
            if k20_bad_dropped < 0 then
                set k20_bad_dropped to 0
            end
            give back {ok: no, keyboard: k20_keyboard, sent: [], results: [], dropped: k20_bad_dropped, irq: 0, reason: "bad_bytes"}
        end
        set k20_sent to []
        set k20_results to []
        set k20_irq to 0
        set k20_ok to yes
        set k20_index to 0
        while k20_index < length(k20_bytes)
            if k20_index >= PS2_KBD_SEND_CAP then
                set k20_extra to length(k20_bytes) - k20_index
                set k20_keyboard to pk_note_byte_loss(k20_keyboard, k20_extra)
                set k20_ok to no
                set k20_index to length(k20_bytes)
            else
                set k20_b to k20_bytes[k20_index]
                set k20_r to pk_keyboard_deliver_sane(k20_keyboard, k20_b)
                set k20_keyboard to k20_r.keyboard
                if k20_r.ok is yes then
                    set k20_sent to push(k20_sent, k20_r.value)
                else
                    set k20_ok to no
                end
                set k20_results to push(k20_results, {ok: k20_r.ok, value: k20_r.value, reason: k20_r.reason})
                if k20_r.irq is 1 then
                    set k20_irq to 1
                end
                set k20_index to k20_index + 1
            end
        end
        set k20_dropped to k20_keyboard.dropped - k20_before_dropped
        if k20_dropped < 0 then
            set k20_dropped to 0
        end
        set k20_reason to "ok"
        if k20_ok is no then
            set k20_reason to "dropped"
        end
        give back {ok: k20_ok, keyboard: k20_keyboard, sent: k20_sent, results: k20_results, dropped: k20_dropped, irq: k20_irq, reason: k20_reason}
    end
    to keyboard_pending(k21_keyboard)
        set k21_keyboard to pk_keyboard_sane_no_tables(k21_keyboard)
        give back controller_pending_output(k21_keyboard.controller) + length(k21_keyboard.inbox)
    end
    to keyboard_has_irq(k22_keyboard)
        set k22_keyboard to pk_keyboard_sane_no_tables(k22_keyboard)
        if length(k22_keyboard.inbox) > 0 then
            if k22_keyboard.controller.irq_enabled is yes and k22_keyboard.controller.keyboard_enabled is yes then
                give back 1
            end
        end
        give back controller_irq_line(k22_keyboard.controller)
    end
    to pk_keyboard_irq_impl(k23_keyboard)
        set k23_events to []
        set k23_text to ""
        set k23_count to 0
        set k23_had to no
        set k23_pre_desync to no
        set k23_pre_out to []
        set k23_pre_bat to no
        set k23_pre_inbox_len to 0
        set k23_pre_raw_index to 0
        set k23_pre_irq_level to 0
        set k23_pre_failed to no
        if pk_keyboard_shape(k23_keyboard) is yes then
            set k23_pre_desync to pk_controller_desynced(k23_keyboard.controller)
            if k23_pre_desync is yes then
                set k23_pre_raw to k23_keyboard.controller
                if is_list(k23_pre_raw.out) is yes then
                    set k23_pre_out to k23_pre_raw.out
                end
                set k23_pre_raw_index to pk_clamped_index(k23_pre_raw.out_index, length(k23_pre_out))
                if pk_is_count(k23_pre_raw.irq_level) is yes then
                    if k23_pre_raw.irq_level > 0 then
                        set k23_pre_irq_level to 1
                    end
                end
                if k23_keyboard.failed_closed is yes then
                    set k23_pre_failed to yes
                end
                if k23_pre_raw.bat_pending is yes then
                    set k23_pre_bat to yes
                end
                if is_list(k23_keyboard.inbox) is yes then
                    set k23_pre_inbox_len to length(k23_keyboard.inbox)
                end
            end
        end
        set k23_keyboard to pk_keyboard_sane(k23_keyboard)
        set k23_ctrl to k23_keyboard.controller
        if k23_pre_desync is yes then
            set k23_pre_pending to length(k23_pre_out) - k23_pre_raw_index
            if k23_pre_pending < 0 then
                set k23_pre_pending to 0
            end
            if k23_pre_bat is yes then
                set k23_pre_pending to k23_pre_pending + 1
            end
            if k23_pre_inbox_len > 0 then
                set k23_ctrl.dropped to pk_sat_add(k23_ctrl.dropped, k23_pre_inbox_len)
            end
            set k23_ctrl.overrun to yes
            set k23_ctrl.out to []
            set k23_ctrl.response_flags to []
            set k23_ctrl.out_index to 0
            set k23_ctrl.bat_pending to no
            set k23_ctrl.pending to ""
            set k23_ctrl.inbuf to 0
            set k23_ctrl.last_was_command to no
            set k23_ctrl to controller_note_irq(k23_ctrl)
            set k23_keyboard.controller to k23_ctrl
            set k23_desync_dropped to k23_pre_pending + k23_pre_inbox_len
            if k23_desync_dropped > 0 then
                set k23_keyboard to pk_note_byte_loss(k23_keyboard, k23_desync_dropped)
            else
                set k23_keyboard to pk_resync_modifiers_core(k23_keyboard)
                set k23_keyboard.resyncs to pk_sat_add(k23_keyboard.resyncs, 1)
            end
            set k23_keyboard.inbox to []
            if k23_pre_failed is yes or k23_desync_dropped > 1 or (k23_desync_dropped > 0 and k23_pre_irq_level is not 1) then
                set k23_keyboard.failed_closed to yes
            else
                set k23_keyboard.failed_closed to no
            end
            give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: "bad_controller_state"}
        end
        if k23_ctrl.bad_state is yes or k23_keyboard.bad_state is yes then
            set k23_bad_dropped to controller_pending_output(k23_ctrl) + length(k23_keyboard.inbox)
            set k23_ctrl.dropped to pk_sat_add(k23_ctrl.dropped, k23_bad_dropped)
            set k23_keyboard to pk_note_byte_loss(k23_keyboard, k23_bad_dropped)
            set k23_ctrl.out to []
            set k23_ctrl.response_flags to []
            set k23_ctrl.out_index to 0
            set k23_ctrl.bat_pending to no
            set k23_ctrl.overrun to no
            set k23_ctrl.pending to ""
            set k23_ctrl.inbuf to 0
            set k23_ctrl.last_was_command to no
            set k23_ctrl to controller_note_irq(k23_ctrl)
            set k23_keyboard.controller to k23_ctrl
            set k23_keyboard.inbox to []
            give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: "bad_controller_state"}
        end
        if k23_ctrl.keyboard_enabled is no then
            set k23_disabled_dropped to controller_pending_output(k23_ctrl) + length(k23_keyboard.inbox)
            set k23_ctrl.dropped to pk_sat_add(k23_ctrl.dropped, k23_disabled_dropped)
            set k23_keyboard to pk_note_byte_loss(k23_keyboard, k23_disabled_dropped)
            if k23_disabled_dropped <= 0 then
                set k23_keyboard to pk_resync_modifiers_core(k23_keyboard)
                set k23_keyboard.resyncs to pk_sat_add(k23_keyboard.resyncs, 1)
            end
            set k23_ctrl.out to []
            set k23_ctrl.response_flags to []
            set k23_ctrl.out_index to 0
            set k23_ctrl.bat_pending to no
            set k23_ctrl.overrun to no
            set k23_ctrl.pending to ""
            set k23_ctrl.inbuf to 0
            set k23_ctrl.last_was_command to no
            set k23_ctrl to controller_note_irq(k23_ctrl)
            set k23_keyboard.controller to k23_ctrl
            set k23_keyboard.inbox to []
            give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: "keyboard_disabled"}
        end
        if k23_keyboard.set_error is yes or k23_keyboard.failed_closed is yes then
            set k23_closed to "fail_closed"
            if k23_keyboard.set_error is yes then
                set k23_closed to "bad_scancode_set"
            end
            set k23_closed_dropped to controller_pending_output(k23_ctrl) + length(k23_keyboard.inbox)
            set k23_ctrl.dropped to pk_sat_add(k23_ctrl.dropped, k23_closed_dropped)
            set k23_keyboard to pk_note_byte_loss(k23_keyboard, k23_closed_dropped)
            if k23_closed_dropped <= 0 then
                set k23_keyboard to pk_resync_modifiers_core(k23_keyboard)
                set k23_keyboard.resyncs to pk_sat_add(k23_keyboard.resyncs, 1)
            end
            set k23_ctrl.out to []
            set k23_ctrl.response_flags to []
            set k23_ctrl.out_index to 0
            set k23_ctrl.bat_pending to no
            set k23_ctrl.overrun to no
            set k23_ctrl.pending to ""
            set k23_ctrl.inbuf to 0
            set k23_ctrl.last_was_command to no
            set k23_ctrl to controller_note_irq(k23_ctrl)
            set k23_keyboard.controller to k23_ctrl
            set k23_keyboard.inbox to []
            give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: k23_closed}
        end
        set k23_inbox to k23_keyboard.inbox
        set k23_keyboard.inbox to []
        set k23_inbox_index to 0
        if controller_has_output(k23_keyboard.controller) is yes or length(k23_inbox) > 0 then
            set k23_had to yes
        end
        while controller_has_output(k23_keyboard.controller) is yes or k23_inbox_index < length(k23_inbox)
            if controller_has_output(k23_keyboard.controller) is no then
                if k23_inbox_index < length(k23_inbox) then
                    set k23_byte to k23_inbox[k23_inbox_index]
                    set k23_inbox_index to k23_inbox_index + 1
                    set k23_before to k23_keyboard.controller.irqs
                    set k23_deliver to controller_receive(k23_keyboard.controller, k23_byte)
                    set k23_keyboard.controller to k23_deliver.controller
                    if k23_deliver.ok is yes then
                        set k23_keyboard.irqs to pk_sat_add(k23_keyboard.irqs, (k23_deliver.controller.irqs - k23_before))
                    else
                        set k23_keyboard to pk_note_byte_loss(k23_keyboard, 1)
                    end
                end
            end
            if controller_has_output(k23_keyboard.controller) is yes then
                set k23_read to controller_read_data(k23_keyboard.controller)
                set k23_keyboard.controller to k23_read.controller
                if k23_read.ok is yes and k23_read.response is not yes then
                    set k23_decoded to keyboard_decode(k23_keyboard, k23_read.value)
                    set k23_keyboard to k23_decoded.keyboard
                    if is_list(k23_decoded.events) is yes then
                        set k23_event_index to 0
                        while k23_event_index < length(k23_decoded.events)
                            set k23_event to k23_decoded.events[k23_event_index]
                            if k23_event is not nothing then
                                set k23_events to push(k23_events, k23_event)
                                set k23_text to k23_text + pk_ensure_text(k23_event.text)
                                set k23_count to k23_count + 1
                            end
                            set k23_event_index to k23_event_index + 1
                        end
                    else
                        if k23_decoded.ok is yes and k23_decoded.event is not nothing then
                            set k23_events to push(k23_events, k23_decoded.event)
                            set k23_text to k23_text + pk_ensure_text(k23_decoded.text)
                            set k23_count to k23_count + 1
                        end
                    end
                end
            end
        end
        set k23_keyboard.controller to controller_note_irq(k23_keyboard.controller)
        set k23_keyboard to keyboard_sync_leds(k23_keyboard)
        if k23_had is yes then
            set k23_keyboard.handled to pk_sat_add(k23_keyboard.handled, 1)
        end
        give back {ok: yes, keyboard: k23_keyboard, events: k23_events, text: k23_text, count: k23_count, irq: keyboard_has_irq(k23_keyboard), reason: "ok"}
    end
    to keyboard_irq(k23_keyboard)
        if pk_keyboard_shape(k23_keyboard) is no then
            set k23_bad_kbd to keyboard_new()
            set k23_bad_kbd.bad_state to yes
            set k23_bad_kbd to pk_note_byte_loss(k23_bad_kbd, 1)
            give back {ok: no, keyboard: k23_bad_kbd, events: [], text: "", count: 0, irq: 0, reason: "bad_state"}
        end
        set k23_init_gate to pk_keyboard_attest_gate(k23_keyboard)
        if k23_init_gate.ok is no then
            give back {ok: no, keyboard: k23_init_gate.keyboard, events: [], text: "", count: 0, irq: 0, reason: "bad_state"}
        end
        set k23_keyboard to k23_init_gate.keyboard
        give back pk_keyboard_irq_impl(k23_keyboard)
    end
    to keyboard_raw_irq(k23r_keyboard)
        if pk_keyboard_shape(k23r_keyboard) is no then
            set k23r_bad_kbd to keyboard_new()
            set k23r_bad_kbd.bad_state to yes
            set k23r_bad_kbd to pk_note_byte_loss(k23r_bad_kbd, 1)
            give back {ok: no, keyboard: k23r_bad_kbd, events: [], text: "", count: 0, irq: 0, reason: "bad_state"}
        end
        set k23r_keyboard to pk_keyboard_sane(k23r_keyboard)
        give back pk_keyboard_irq_impl(k23r_keyboard)
    end
    to keyboard_read_char(k24_keyboard)
        set k24_keyboard to pk_keyboard_sane_no_tables(k24_keyboard)
        set k24_total to length(k24_keyboard.queue)
        set k24_index to pk_clamped_index(k24_keyboard.queue_index, k24_total)
        set k24_keyboard.queue_index to k24_index
        if k24_index >= k24_total then
            set k24_keyboard.queue to []
            set k24_keyboard.queue_index to 0
            give back {ok: no, keyboard: k24_keyboard, text: "", newline: no, reason: "empty"}
        end
        set k24_entry to k24_keyboard.queue[k24_index]
        if is_text(k24_entry) is no then
            set k24_keyboard.dropped to pk_sat_add(k24_keyboard.dropped, 1)
            set k24_index to k24_index + 1
            set k24_keyboard.queue_index to k24_index
            set k24_keyboard.reads to pk_sat_add(k24_keyboard.reads, 1)
            if k24_index >= k24_total then
                set k24_keyboard.queue to []
                set k24_keyboard.queue_index to 0
            else
                if k24_index * 2 >= k24_total then
                    set k24_keyboard to pk_queue_compact(k24_keyboard)
                end
            end
            give back {ok: no, keyboard: k24_keyboard, text: "", newline: no, reason: "bad_queue_entry"}
        end
        set k24_keyboard to pk_queue_sanitize_entry(k24_keyboard, k24_index)
        set k24_total to length(k24_keyboard.queue)
        set k24_entry to k24_keyboard.queue[k24_index]
        if k24_entry is "" then
            set k24_index to k24_index + 1
            set k24_keyboard.queue_index to k24_index
            set k24_keyboard.reads to pk_sat_add(k24_keyboard.reads, 1)
            if k24_index >= k24_total then
                set k24_keyboard.queue to []
                set k24_keyboard.queue_index to 0
            else
                if k24_index * 2 >= k24_total then
                    set k24_keyboard to pk_queue_compact(k24_keyboard)
                end
            end
            give back {ok: no, keyboard: k24_keyboard, text: "", newline: no, reason: "empty_entry"}
        end
        if pk_text_within_bytes(k24_entry, PS2_QUEUE_ENTRY_CAP) is no then
            set k24_entry to pk_cap_text_bytes(k24_entry, PS2_QUEUE_ENTRY_CAP)
            set k24_keyboard.dropped to pk_sat_add(k24_keyboard.dropped, 1)
        end
        set k24_entry_text to pk_ensure_text(k24_entry)
        set k24_char to k24_entry_text
        set k24_rest to ""
        if length(k24_entry_text) > 1 then
            set k24_char to text.slice(k24_entry_text, 0, 1)
            set k24_rest to text.slice(k24_entry_text, 1, length(k24_entry_text) - 1)
        end
        set k24_keyboard.reads to pk_sat_add(k24_keyboard.reads, 1)
        if k24_rest is not "" then
            set k24_new_queue to []
            set k24_i to 0
            while k24_i < k24_total
                if k24_i is k24_index then
                    set k24_new_queue to push(k24_new_queue, k24_rest)
                else
                    set k24_new_queue to push(k24_new_queue, k24_keyboard.queue[k24_i])
                end
                set k24_i to k24_i + 1
            end
            set k24_keyboard.queue to k24_new_queue
            set k24_keyboard.queue_index to k24_index
        else
            set k24_index to k24_index + 1
            set k24_keyboard.queue_index to k24_index
            if k24_index >= k24_total then
                set k24_keyboard.queue to []
                set k24_keyboard.queue_index to 0
            else
                if k24_index * 2 >= k24_total then
                    set k24_keyboard to pk_queue_compact(k24_keyboard)
                end
            end
        end
        set k24_newline to no
        if k24_char is "\n" then
            set k24_newline to yes
        end
        give back {ok: yes, keyboard: k24_keyboard, text: k24_char, newline: k24_newline, reason: "ok"}
    end
    to keyboard_read_line(k25_keyboard)
        set k25_keyboard to pk_keyboard_sane_no_tables(k25_keyboard)
        set k25_total to length(k25_keyboard.queue)
        set k25_start to pk_clamped_index(k25_keyboard.queue_index, k25_total)
        set k25_keyboard.queue_index to k25_start
        if k25_start >= k25_total then
            set k25_keyboard.queue to []
            set k25_keyboard.queue_index to 0
            give back {ok: no, keyboard: k25_keyboard, text: "", truncated: no, reason: "empty"}
        end
        set k25_index to k25_start
        set k25_found to no
        set k25_newline to 0
        set k25_scan_damaged to no
        while k25_index < length(k25_keyboard.queue) and k25_found is no
            set k25_before_drop to k25_keyboard.dropped
            set k25_keyboard to pk_queue_sanitize_entry(k25_keyboard, k25_index)
            if k25_keyboard.dropped > k25_before_drop then
                set k25_scan_damaged to yes
            end
            set k25_total to length(k25_keyboard.queue)
            if k25_index >= k25_total then
                set k25_index to k25_total
            else
                if k25_keyboard.queue[k25_index] is "\n" then
                    set k25_found to yes
                    set k25_newline to k25_index
                else
                    set k25_index to k25_index + 1
                end
            end
        end
        if k25_found is no then
            give back {ok: no, keyboard: k25_keyboard, text: "", truncated: no, reason: "partial"}
        end
        set k25_text to ""
        set k25_used to 0
        set k25_truncated to no
        if k25_scan_damaged is yes then
            set k25_truncated to yes
        end
        set k25_reserve to 1
        set k25_j to k25_start
        while k25_j <= k25_newline
            set k25_entry to k25_keyboard.queue[k25_j]
            set k25_add to ""
            if is_text(k25_entry) is no then
                set k25_keyboard.dropped to pk_sat_add(k25_keyboard.dropped, 1)
                set k25_truncated to yes
            else
                if pk_text_within_bytes(k25_entry, PS2_QUEUE_ENTRY_CAP) is no then
                    set k25_before_chars to length(k25_entry)
                    set k25_entry to pk_cap_text_bytes(k25_entry, PS2_QUEUE_ENTRY_CAP)
                    set k25_lost_chars to k25_before_chars - length(k25_entry)
                    if k25_lost_chars < 1 then
                        set k25_lost_chars to 1
                    end
                    set k25_keyboard.dropped to pk_sat_add(k25_keyboard.dropped, k25_lost_chars)
                    set k25_truncated to yes
                end
                set k25_add to pk_ensure_text(k25_entry)
            end
            set k25_add_bytes to length(bytes_from_text(pk_ensure_text(k25_add)))
            if k25_add is "\n" and k25_j is k25_newline then
                if k25_used < PS2_QUEUE_CAP then
                    set k25_text to k25_text + "\n"
                    set k25_used to k25_used + 1
                else
                    set k25_keyboard.dropped to pk_sat_add(k25_keyboard.dropped, 1)
                    set k25_truncated to yes
                end
            else
                set k25_budget to PS2_QUEUE_CAP - k25_reserve
                if k25_used + k25_add_bytes <= k25_budget then
                    set k25_text to k25_text + k25_add
                    set k25_used to k25_used + k25_add_bytes
                else
                    set k25_room to k25_budget - k25_used
                    if k25_room > 0 and k25_add_bytes > 0 then
                        set k25_prefix to pk_cap_text_bytes(k25_add, k25_room)
                        set k25_text to k25_text + k25_prefix
                        set k25_used to k25_used + length(bytes_from_text(pk_ensure_text(k25_prefix)))
                    else
                        set k25_prefix to ""
                    end
                    set k25_clipped_chars to length(k25_add) - length(k25_prefix)
                    if k25_clipped_chars < 1 then
                        set k25_clipped_chars to 1
                    end
                    set k25_keyboard.dropped to pk_sat_add(k25_keyboard.dropped, k25_clipped_chars)
                    set k25_truncated to yes
                end
            end
            set k25_j to k25_j + 1
        end
        set k25_keyboard.reads to pk_sat_add(k25_keyboard.reads, (k25_newline - k25_start + 1))
        set k25_keyboard.queue_index to k25_newline + 1
        set k25_keyboard to pk_queue_compact(k25_keyboard)
        give back {ok: yes, keyboard: k25_keyboard, text: k25_text, truncated: k25_truncated, reason: "ok"}
    end
    to keyboard_gate_send(gs_keyboard, gs_byte)
        set gs_check to keyboard_require_init(gs_keyboard)
        if gs_check.ok is no then
            give back {ok: no, keyboard: gs_check.keyboard, value: 0, irq: 0, reason: gs_check.reason}
        end
        give back keyboard_send(gs_check.keyboard, gs_byte)
    end
    to keyboard_gate_send_bytes(gsb_keyboard, gsb_bytes)
        set gsb_check to keyboard_require_init(gsb_keyboard)
        if gsb_check.ok is no then
            give back {ok: no, keyboard: gsb_check.keyboard, sent: [], results: [], dropped: gsb_check.dropped, irq: 0, reason: gsb_check.reason}
        end
        give back keyboard_send_bytes(gsb_check.keyboard, gsb_bytes)
    end
    to keyboard_gate_irq(gi_keyboard)
        set gi_check to keyboard_require_init(gi_keyboard)
        if gi_check.ok is no then
            give back {ok: no, keyboard: gi_check.keyboard, events: [], text: "", count: 0, irq: 0, reason: gi_check.reason}
        end
        give back keyboard_irq(gi_check.keyboard)
    end
    to keyboard_gate_read_char(gc_keyboard)
        set gc_check to keyboard_require_init(gc_keyboard)
        if gc_check.ok is no then
            give back {ok: no, keyboard: gc_check.keyboard, text: "", reason: gc_check.reason}
        end
        give back keyboard_read_char(gc_check.keyboard)
    end
    to keyboard_gate_read_line(gl_keyboard)
        set gl_check to keyboard_require_init(gl_keyboard)
        if gl_check.ok is no then
            give back {ok: no, keyboard: gl_check.keyboard, text: "", truncated: no, reason: gl_check.reason}
        end
        give back keyboard_read_line(gl_check.keyboard)
    end
    to keyboard_clear_buffer(k26_keyboard)
        set k26_keyboard to pk_keyboard_sane_no_tables(k26_keyboard)
        set k26_dirty to no
        if k26_keyboard.extended is yes or k26_keyboard.break_pending is yes then
            set k26_dirty to yes
        end
        if k26_keyboard.pause_remaining > 0 then
            set k26_dirty to yes
        end
        if k26_keyboard.shift is yes or k26_keyboard.ctrl is yes or k26_keyboard.alt is yes then
            set k26_dirty to yes
        end
        if k26_keyboard.left_shift is yes or k26_keyboard.right_shift is yes then
            set k26_dirty to yes
        end
        if k26_keyboard.left_ctrl is yes or k26_keyboard.right_ctrl is yes then
            set k26_dirty to yes
        end
        if k26_keyboard.left_alt is yes or k26_keyboard.right_alt is yes then
            set k26_dirty to yes
        end
        if length(k26_keyboard.pressed) > 0 then
            set k26_dirty to yes
        end
        set k26_keyboard.dropped to pk_sat_add(k26_keyboard.dropped, length(k26_keyboard.inbox))
        set k26_keyboard.queue to []
        set k26_keyboard.queue_index to 0
        set k26_keyboard.typed to ""
        set k26_keyboard.typed_chars to 0
        set k26_keyboard.typed_bytes to 0
        set k26_keyboard.typed_ascii to yes
        set k26_keyboard.typed_verified to ""
        set k26_keyboard.typed_verified_bytes to 0
        set k26_keyboard.typed_verified_ascii to yes
        set k26_keyboard.events to []
        set k26_keyboard.last_event to nothing
        set k26_keyboard.inbox to []
        set k26_keyboard.led_pending to no
        set k26_keyboard to pk_resync_modifiers_core(k26_keyboard)
        if k26_dirty is yes then
            set k26_keyboard.resyncs to pk_sat_add(k26_keyboard.resyncs, 1)
        end
        give back k26_keyboard
    end
    to keyboard_flush(k27_keyboard)
        set k27_keyboard to pk_keyboard_sane_no_tables(k27_keyboard)
        set k27_dirty to no
        if k27_keyboard.extended is yes or k27_keyboard.break_pending is yes then
            set k27_dirty to yes
        end
        if k27_keyboard.pause_remaining > 0 then
            set k27_dirty to yes
        end
        if k27_keyboard.shift is yes or k27_keyboard.ctrl is yes or k27_keyboard.alt is yes then
            set k27_dirty to yes
        end
        if k27_keyboard.left_shift is yes or k27_keyboard.right_shift is yes then
            set k27_dirty to yes
        end
        if k27_keyboard.left_ctrl is yes or k27_keyboard.right_ctrl is yes then
            set k27_dirty to yes
        end
        if k27_keyboard.left_alt is yes or k27_keyboard.right_alt is yes then
            set k27_dirty to yes
        end
        if length(k27_keyboard.pressed) > 0 then
            set k27_dirty to yes
        end
        set k27_ctrl to k27_keyboard.controller
        set k27_keyboard.dropped to pk_sat_add(k27_keyboard.dropped, controller_pending_output(k27_ctrl))
        set k27_ctrl.out to []
        set k27_ctrl.response_flags to []
        set k27_ctrl.out_index to 0
        set k27_ctrl.bat_pending to no
        set k27_ctrl.overrun to no
        set k27_ctrl.pending to ""
        set k27_ctrl.last_was_command to no
        set k27_ctrl to controller_note_irq(k27_ctrl)
        set k27_keyboard.controller to k27_ctrl
        set k27_keyboard.events to []
        set k27_keyboard.queue to []
        set k27_keyboard.queue_index to 0
        set k27_keyboard.typed to ""
        set k27_keyboard.typed_chars to 0
        set k27_keyboard.typed_bytes to 0
        set k27_keyboard.typed_ascii to yes
        set k27_keyboard.typed_verified to ""
        set k27_keyboard.typed_verified_bytes to 0
        set k27_keyboard.typed_verified_ascii to yes
        set k27_keyboard.last_event to nothing
        set k27_keyboard.inbox to pk_ensure_list(k27_keyboard.inbox)
        set k27_keyboard.dropped to pk_sat_add(k27_keyboard.dropped, length(k27_keyboard.inbox))
        set k27_keyboard.inbox to []
        set k27_keyboard.led_pending to no
        set k27_keyboard to pk_resync_modifiers_core(k27_keyboard)
        if k27_dirty is yes then
            set k27_keyboard.resyncs to pk_sat_add(k27_keyboard.resyncs, 1)
        end
        give back k27_keyboard
    end
    to keyboard_modifiers(k28_keyboard)
        set k28_keyboard to pk_keyboard_sane_no_tables(k28_keyboard)
        give back {shift: k28_keyboard.shift, ctrl: k28_keyboard.ctrl, alt: k28_keyboard.alt, caps: k28_keyboard.caps, num: k28_keyboard.num, scroll: k28_keyboard.scroll, leds: k28_keyboard.leds}
    end
    to pk_deep_copy_shallow(ds_value)
        if is_list(ds_value) is no then
            give back ds_value
        end
        set ds_out to []
        set ds_i to 0
        while ds_i < length(ds_value)
            set ds_out to push(ds_out, ds_value[ds_i])
            set ds_i to ds_i + 1
        end
        give back ds_out
    end
    to pk_deep_copy_value(dc_value)
        if is_list(dc_value) is no then
            give back dc_value
        end
        set dc_out to []
        set dc_i to 0
        while dc_i < length(dc_value)
            set dc_item to dc_value[dc_i]
            if is_list(dc_item) is yes then
                set dc_item to pk_deep_copy_shallow(dc_item)
            end
            set dc_out to push(dc_out, dc_item)
            set dc_i to dc_i + 1
        end
        give back dc_out
    end
    to pk_clone_controller_stats(cc_ctrl)
        if pk_controller_shape(cc_ctrl) is no then
            give back cc_ctrl
        end
        give back {kind: "i8042", config: cc_ctrl.config, out: pk_deep_copy_value(cc_ctrl.out), out_index: cc_ctrl.out_index, response_flags: pk_deep_copy_value(cc_ctrl.response_flags), pending: cc_ctrl.pending, command_count: cc_ctrl.command_count, data_writes: cc_ctrl.data_writes, commands: cc_ctrl.commands, reads: cc_ctrl.reads, writes: cc_ctrl.writes, irqs: cc_ctrl.irqs, dropped: cc_ctrl.dropped, acks: cc_ctrl.acks, irq_level: cc_ctrl.irq_level, overrun: cc_ctrl.overrun, bat_pending: cc_ctrl.bat_pending, irq_enabled: cc_ctrl.irq_enabled, keyboard_enabled: cc_ctrl.keyboard_enabled, aux_enabled: cc_ctrl.aux_enabled, self_test_ok: cc_ctrl.self_test_ok, last_command: cc_ctrl.last_command, last_was_command: cc_ctrl.last_was_command, inbuf: cc_ctrl.inbuf, self_test_seq: cc_ctrl.self_test_seq, self_test_token: cc_ctrl.self_test_token, bad_state: cc_ctrl.bad_state, resyncs: cc_ctrl.resyncs}
    end
    to pk_clone_keyboard_stats(ck_keyboard)
        if pk_keyboard_shape(ck_keyboard) is no then
            give back keyboard_new()
        end
        set ck_ctrl to ck_keyboard.controller
        if pk_controller_shape(ck_ctrl) is yes then
            set ck_ctrl to pk_clone_controller_stats(ck_ctrl)
        end
        give back {kind: "ps2-keyboard", controller: ck_ctrl, scancode_set: ck_keyboard.scancode_set, set_error: ck_keyboard.set_error, set1_names: pk_deep_copy_value(ck_keyboard.set1_names), set1_ext_names: pk_deep_copy_value(ck_keyboard.set1_ext_names), set1_keypad_names: pk_deep_copy_value(ck_keyboard.set1_keypad_names), set2_names: pk_deep_copy_value(ck_keyboard.set2_names), set2_ext_names: pk_deep_copy_value(ck_keyboard.set2_ext_names), extended: ck_keyboard.extended, break_pending: ck_keyboard.break_pending, pause_remaining: ck_keyboard.pause_remaining, pause_expected: pk_deep_copy_value(ck_keyboard.pause_expected), pause_buffer: pk_deep_copy_value(ck_keyboard.pause_buffer), pause_seq: pk_deep_copy_value(ck_keyboard.pause_seq), shift: ck_keyboard.shift, ctrl: ck_keyboard.ctrl, alt: ck_keyboard.alt, left_shift: ck_keyboard.left_shift, right_shift: ck_keyboard.right_shift, left_ctrl: ck_keyboard.left_ctrl, right_ctrl: ck_keyboard.right_ctrl, left_alt: ck_keyboard.left_alt, right_alt: ck_keyboard.right_alt, caps: ck_keyboard.caps, num: ck_keyboard.num, num_explicit: ck_keyboard.num_explicit, scroll: ck_keyboard.scroll, init: ck_keyboard.init, init_reason: ck_keyboard.init_reason, failed_closed: ck_keyboard.failed_closed, self_test: ck_keyboard.self_test, interface_ok: ck_keyboard.interface_ok, config: ck_keyboard.config, leds: ck_keyboard.leds, led_writes: ck_keyboard.led_writes, bytes: ck_keyboard.bytes, makes: ck_keyboard.makes, breaks: ck_keyboard.breaks, unknown: ck_keyboard.unknown, irqs: ck_keyboard.irqs, handled: ck_keyboard.handled, reads: ck_keyboard.reads, dropped: ck_keyboard.dropped, overflow: ck_keyboard.overflow, inbox: pk_deep_copy_value(ck_keyboard.inbox), led_pending: ck_keyboard.led_pending, events: pk_deep_copy_value(ck_keyboard.events), queue: pk_deep_copy_value(ck_keyboard.queue), queue_index: ck_keyboard.queue_index, typed: ck_keyboard.typed, typed_chars: ck_keyboard.typed_chars, typed_bytes: ck_keyboard.typed_bytes, typed_ascii: ck_keyboard.typed_ascii, typed_verified: ck_keyboard.typed_verified, typed_verified_bytes: ck_keyboard.typed_verified_bytes, typed_verified_ascii: ck_keyboard.typed_verified_ascii, pressed: pk_deep_copy_value(ck_keyboard.pressed), resyncs: ck_keyboard.resyncs, attested: ck_keyboard.attested, attest_token: ck_keyboard.attest_token, gate_fail_sig: ck_keyboard.gate_fail_sig, bad_state: ck_keyboard.bad_state, last_event: ck_keyboard.last_event}
    end
    to pk_controller_copy(cc_ctrl)
        give back pk_clone_controller_stats(cc_ctrl)
    end
    to pk_keyboard_copy(ck_keyboard)
        give back pk_clone_keyboard_stats(ck_keyboard)
    end
    to keyboard_stats(k29_keyboard)
        set k29_keyboard to pk_clone_keyboard_stats(k29_keyboard)
        set k29_keyboard to pk_keyboard_sane_full(k29_keyboard)
        set k29_keyboard to pk_keyboard_queue_entries_sane(k29_keyboard)
        set k29_type_text to k29_keyboard.typed
        set k29_q_total to length(k29_keyboard.queue)
        set k29_q_index to pk_clamped_index(k29_keyboard.queue_index, k29_q_total)
        set k29_queued to 0
        set k29_qi to k29_q_index
        while k29_qi < k29_q_total
            if is_text(k29_keyboard.queue[k29_qi]) is yes then
                set k29_queued to k29_queued + 1
            end
            set k29_qi to k29_qi + 1
        end
        set k29_dropped to k29_keyboard.dropped
        give back {scancode_set: k29_keyboard.scancode_set, set_error: k29_keyboard.set_error, init: k29_keyboard.init, init_reason: k29_keyboard.init_reason, failed_closed: k29_keyboard.failed_closed, self_test: k29_keyboard.self_test, interface_ok: k29_keyboard.interface_ok, config: k29_keyboard.config, bytes: k29_keyboard.bytes, makes: k29_keyboard.makes, breaks: k29_keyboard.breaks, unknown: k29_keyboard.unknown, irqs: k29_keyboard.irqs, handled: k29_keyboard.handled, reads: k29_keyboard.reads, dropped: k29_dropped, overflow: k29_keyboard.overflow, inbox: length(k29_keyboard.inbox), led_pending: k29_keyboard.led_pending, events: length(k29_keyboard.events), queued: k29_queued, typed: k29_type_text, typed_chars: k29_keyboard.typed_chars, typed_bytes: k29_keyboard.typed_bytes, typed_ascii: k29_keyboard.typed_ascii, leds: k29_keyboard.leds, led_writes: k29_keyboard.led_writes, pending: keyboard_pending(k29_keyboard), irq_line: keyboard_has_irq(k29_keyboard), resyncs: k29_keyboard.resyncs, pressed: length(k29_keyboard.pressed), attested: k29_keyboard.attested, bad_state: k29_keyboard.bad_state}
    end
    to pk_reset_modifier_state(rms_keyboard)
        set rms_keyboard.shift to no
        set rms_keyboard.ctrl to no
        set rms_keyboard.alt to no
        set rms_keyboard.left_shift to no
        set rms_keyboard.right_shift to no
        set rms_keyboard.left_ctrl to no
        set rms_keyboard.right_ctrl to no
        set rms_keyboard.left_alt to no
        set rms_keyboard.right_alt to no
        set rms_keyboard.caps to no
        set rms_keyboard.num to no
        set rms_keyboard.num_explicit to no
        set rms_keyboard.scroll to no
        set rms_keyboard.leds to 0
        set rms_keyboard.pressed to []
        give back rms_keyboard
    end
    to keyboard_fail_closed(kfc_keyboard, kfc_reason)
        set kfc_keyboard to pk_keyboard_sane(kfc_keyboard)
        set kfc_ctrl to kfc_keyboard.controller
        set kfc_keyboard.dropped to pk_sat_add(kfc_keyboard.dropped, length(kfc_keyboard.inbox) + controller_pending_output(kfc_ctrl))
        set kfc_ctrl.irq_enabled to no
        set kfc_ctrl.keyboard_enabled to no
        set kfc_ctrl.self_test_ok to no
        set kfc_ctrl.out to []
        set kfc_ctrl.response_flags to []
        set kfc_ctrl.out_index to 0
        set kfc_ctrl.pending to ""
        set kfc_ctrl.inbuf to 0
        set kfc_ctrl.bat_pending to no
        set kfc_ctrl.overrun to no
        set kfc_ctrl.last_was_command to no
        set kfc_ctrl.self_test_token to 0
        set kfc_ctrl.config to pk_set_bit(kfc_ctrl.config, 0, 0)
        set kfc_ctrl.config to pk_set_bit(kfc_ctrl.config, 4, 1)
        set kfc_ctrl to controller_note_irq(kfc_ctrl)
        set kfc_keyboard.controller to kfc_ctrl
        set kfc_keyboard.config to kfc_ctrl.config
        set kfc_keyboard.init to no
        set kfc_keyboard.init_reason to kfc_reason
        set kfc_keyboard.failed_closed to yes
        set kfc_keyboard.self_test to no
        set kfc_keyboard.interface_ok to no
        set kfc_keyboard.inbox to []
        set kfc_keyboard.queue to []
        set kfc_keyboard.queue_index to 0
        set kfc_keyboard.events to []
        set kfc_keyboard.typed to ""
        set kfc_keyboard.typed_chars to 0
        set kfc_keyboard.typed_bytes to 0
        set kfc_keyboard.typed_ascii to yes
        set kfc_keyboard.typed_verified to ""
        set kfc_keyboard.typed_verified_bytes to 0
        set kfc_keyboard.typed_verified_ascii to yes
        set kfc_keyboard.attested to no
        set kfc_keyboard.attest_token to 0
        set kfc_keyboard.bad_state to no
        if kfc_keyboard.controller.bad_state is yes then
            set kfc_keyboard.bad_state to yes
        end
        set kfc_keyboard.last_event to nothing
        set kfc_keyboard.led_pending to no
        set kfc_keyboard.extended to no
        set kfc_keyboard.break_pending to no
        set kfc_keyboard.pause_remaining to 0
        set kfc_keyboard.pause_expected to []
        set kfc_keyboard.pause_buffer to []
        set kfc_keyboard.pause_seq to []
        set kfc_keyboard.gate_fail_sig to 0
        set kfc_keyboard to pk_reset_modifier_state(kfc_keyboard)
        give back kfc_keyboard
    end
    to keyboard_init(k30_keyboard)
        set k30_pre_desync to no
        set k30_pre_closed to no
        set k30_pre_overrun to no
        if pk_keyboard_shape(k30_keyboard) is yes then
            if k30_keyboard.failed_closed is yes then
                set k30_pre_closed to yes
            end
            if pk_controller_shape(k30_keyboard.controller) is yes then
                if pk_controller_desynced(k30_keyboard.controller) is yes then
                    set k30_pre_desync to yes
                end
                if k30_keyboard.controller.overrun is yes then
                    set k30_pre_overrun to yes
                end
            end
        end
        set k30_keyboard to pk_keyboard_sane(k30_keyboard)
        if k30_pre_desync is yes or (k30_pre_closed is yes and k30_pre_overrun is yes) then
            set k30_bad to keyboard_fail_closed(k30_keyboard, "bad_controller_state")
            set k30_bad.bad_state to yes
            set k30_bad_ctrl to k30_bad.controller
            set k30_bad_ctrl.bad_state to yes
            set k30_bad.controller to k30_bad_ctrl
            give back k30_bad
        end
        if k30_keyboard.bad_state is yes or k30_keyboard.controller.bad_state is yes then
            set k30_bad to keyboard_fail_closed(k30_keyboard, "bad_controller_state")
            set k30_bad.bad_state to yes
            set k30_bad_ctrl to k30_bad.controller
            set k30_bad_ctrl.bad_state to yes
            set k30_bad.controller to k30_bad_ctrl
            give back k30_bad
        end
        set k30_keyboard.self_test to no
        set k30_keyboard.interface_ok to no
        set k30_keyboard.attested to no
        set k30_keyboard.attest_token to 0
        set k30_reset_ctrl to k30_keyboard.controller
        set k30_reset_ctrl.self_test_ok to no
        set k30_keyboard.controller to k30_reset_ctrl
        set k30_stale to no
        if controller_has_output(k30_keyboard.controller) is yes then
            set k30_stale to yes
        end
        if length(k30_keyboard.inbox) > 0 then
            set k30_stale to yes
        end
        if k30_keyboard.controller.pending is not "" then
            set k30_stale to yes
        end
        if k30_keyboard.controller.bat_pending is yes then
            set k30_stale to yes
        end
        set k30_keyboard to keyboard_flush(k30_keyboard)
        set k30_keyboard to pk_reset_modifier_state(k30_keyboard)
        if k30_keyboard.set_error is yes then
            give back keyboard_fail_closed(k30_keyboard, "bad_scancode_set")
        end
        if k30_stale is yes then
            give back keyboard_fail_closed(k30_keyboard, "self_test")
        end
        set k30_ctrl to k30_keyboard.controller
        set k30_self to controller_command(k30_ctrl, PS2_CMD_SELF_TEST)
        set k30_ctrl to k30_self.controller
        if k30_self.ok is no then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "self_test")
        end
        set k30_self_read to controller_read_data(k30_ctrl)
        set k30_ctrl to k30_self_read.controller
        if k30_self_read.ok is no or k30_self_read.response is not yes or k30_self_read.value is not PS2_SELFTEST_OK then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "self_test")
        end
        set k30_keyboard.self_test to yes
        set k30_iface to controller_command(k30_ctrl, PS2_CMD_IFACE_TEST)
        set k30_ctrl to k30_iface.controller
        if k30_iface.ok is no then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "interface")
        end
        set k30_iface_read to controller_read_data(k30_ctrl)
        set k30_ctrl to k30_iface_read.controller
        if k30_iface_read.ok is no or k30_iface_read.response is not yes or k30_iface_read.value is not PS2_IFACE_OK then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "interface")
        end
        set k30_keyboard.interface_ok to yes
        set k30_disable to controller_command(k30_ctrl, PS2_CMD_DISABLE_KBD)
        set k30_ctrl to k30_disable.controller
        if k30_disable.ok is no then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "disable")
        end
        set k30_config_cmd to controller_command(k30_ctrl, PS2_CMD_READ_CONFIG)
        set k30_ctrl to k30_config_cmd.controller
        if k30_config_cmd.ok is no then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "config_read")
        end
        set k30_config_read to controller_read_data(k30_ctrl)
        set k30_ctrl to k30_config_read.controller
        if k30_config_read.ok is no or k30_config_read.response is not yes or pk_is_byte(k30_config_read.value) is no then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "config_read")
        end
        set k30_config to floor(k30_config_read.value)
        set k30_config to pk_set_bit(k30_config, 0, 1)
        set k30_config to pk_set_bit(k30_config, 4, 0)
        set k30_write_cmd to controller_command(k30_ctrl, PS2_CMD_WRITE_CONFIG)
        set k30_ctrl to k30_write_cmd.controller
        if k30_write_cmd.ok is no then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "config_write")
        end
        set k30_write to controller_write_data(k30_ctrl, k30_config)
        set k30_ctrl to k30_write.controller
        if k30_write.ok is no or k30_write.reason is not "write_config" then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "config_write")
        end
        set k30_enable to controller_command(k30_ctrl, PS2_CMD_ENABLE_KBD)
        set k30_ctrl to k30_enable.controller
        if k30_enable.ok is no or k30_enable.reason is not "keyboard_enabled" or k30_ctrl.keyboard_enabled is no then
            set k30_keyboard.controller to k30_ctrl
            give back keyboard_fail_closed(k30_keyboard, "enable")
        end
        set k30_keyboard.controller to k30_ctrl
        set k30_keyboard.config to k30_config
        set k30_keyboard.init to yes
        set k30_keyboard.init_reason to "ok"
        set k30_keyboard.failed_closed to no
        set k30_keyboard.bad_state to no
        set k30_keyboard.gate_fail_sig to 0
        set k30_keyboard.attested to yes
        set k30_keyboard.attest_token to k30_ctrl.self_test_token
        give back k30_keyboard
    end
    to pk_machine_shape(m0_value)
        if m0_value is nothing then
            give back no
        end
        if is_list(m0_value) is yes then
            give back no
        end
        if is_text(m0_value) is yes then
            give back no
        end
        if is_number(m0_value) is yes then
            give back no
        end
        if m0_value is yes then
            give back no
        end
        if m0_value is no then
            give back no
        end
        if m0_value.kind is not "ps2-keyboard-machine" then
            give back no
        end
        give back yes
    end
    to pk_machine_sane(m0_machine)
        if pk_machine_shape(m0_machine) is no then
            set m0_bad to keyboard_machine_new()
            set m0_bad.bad_state to yes
            set m0_bad.keyboard to keyboard_fail_closed(m0_bad.keyboard, "bad_machine_state")
            give back m0_bad
        end
        set m0_machine.kind to "ps2-keyboard-machine"
        if pk_is_bool(m0_machine.bad_state) is no then
            if m0_machine.bad_state is nothing then
                set m0_machine.bad_state to no
            else
                set m0_machine.bad_state to yes
            end
        end
        if pk_keyboard_shape(m0_machine.keyboard) is no then
            set m0_machine.keyboard to keyboard_fail_closed(keyboard_new(), "bad_keyboard_state")
            set m0_machine.bad_state to yes
        else
            set m0_machine.keyboard to pk_keyboard_sane(m0_machine.keyboard)
        end
        set m0_machine.irq to PS2_IRQ_KEYBOARD
        set m0_machine.vector to PS2_VECTOR_KEYBOARD
        set m0_machine.data_port to PS2_DATA_PORT
        set m0_machine.status_port to PS2_STATUS_PORT
        set m0_machine.command_port to PS2_COMMAND_PORT
        set m0_machine.mouse_irq to PS2_IRQ_MOUSE
        set m0_machine.irqs to pk_ensure_count(m0_machine.irqs)
        set m0_machine.handled to pk_ensure_count(m0_machine.handled)
        give back m0_machine
    end
    to keyboard_machine_new()
        set m1_keyboard to keyboard_init(keyboard_new())
        give back {kind: "ps2-keyboard-machine", keyboard: m1_keyboard, irq: PS2_IRQ_KEYBOARD, vector: PS2_VECTOR_KEYBOARD, data_port: PS2_DATA_PORT, status_port: PS2_STATUS_PORT, command_port: PS2_COMMAND_PORT, mouse_irq: PS2_IRQ_MOUSE, irqs: 0, handled: 0, bad_state: no}
    end
    to keyboard_machine_send(m2_machine, m2_byte)
        set m2_machine to pk_machine_sane(m2_machine)
        if m2_machine.bad_state is yes then
            give back {ok: no, machine: m2_machine, keyboard: m2_machine.keyboard, value: 0, irq: 0, reason: "bad_machine_state"}
        end
        set m2_before to m2_machine.keyboard
        set m2_result to keyboard_send(m2_before, m2_byte)
        set m2_machine.keyboard to m2_result.keyboard
        set m2_delta to m2_result.keyboard.irqs - m2_before.irqs
        if m2_delta > 0 then
            set m2_machine.irqs to pk_sat_add(m2_machine.irqs, m2_delta)
        end
        give back {ok: m2_result.ok, machine: m2_machine, keyboard: m2_result.keyboard, value: m2_result.value, irq: m2_result.irq, reason: m2_result.reason}
    end
    to keyboard_machine_send_bytes(m3_machine, m3_bytes)
        set m3_machine to pk_machine_sane(m3_machine)
        if m3_machine.bad_state is yes then
            give back {ok: no, machine: m3_machine, keyboard: m3_machine.keyboard, sent: [], results: [], dropped: 0, irq: 0, reason: "bad_machine_state"}
        end
        set m3_before to m3_machine.keyboard
        set m3_result to keyboard_send_bytes(m3_before, m3_bytes)
        set m3_machine.keyboard to m3_result.keyboard
        set m3_delta to m3_result.keyboard.irqs - m3_before.irqs
        if m3_delta > 0 then
            set m3_machine.irqs to pk_sat_add(m3_machine.irqs, m3_delta)
        end
        give back {ok: m3_result.ok, machine: m3_machine, keyboard: m3_result.keyboard, sent: m3_result.sent, results: m3_result.results, dropped: m3_result.dropped, irq: m3_result.irq, reason: m3_result.reason}
    end
    to keyboard_machine_irq(m4_machine)
        set m4_machine to pk_machine_sane(m4_machine)
        if m4_machine.bad_state is yes then
            give back {ok: no, machine: m4_machine, keyboard: m4_machine.keyboard, events: [], text: "", count: 0, irq: 0, reason: "bad_machine_state"}
        end
        set m4_before to m4_machine.keyboard
        set m4_result to keyboard_irq(m4_before)
        set m4_machine.keyboard to m4_result.keyboard
        set m4_handled_delta to m4_result.keyboard.handled - m4_before.handled
        if m4_handled_delta > 0 then
            set m4_machine.handled to pk_sat_add(m4_machine.handled, m4_handled_delta)
        end
        set m4_irq_delta to m4_result.keyboard.irqs - m4_before.irqs
        if m4_irq_delta > 0 then
            set m4_machine.irqs to pk_sat_add(m4_machine.irqs, m4_irq_delta)
        end
        give back {ok: m4_result.ok, machine: m4_machine, keyboard: m4_result.keyboard, events: m4_result.events, text: m4_result.text, count: m4_result.count, irq: m4_result.irq, reason: m4_result.reason}
    end
    to keyboard_machine_read_char(m5_machine)
        set m5_machine to pk_machine_sane(m5_machine)
        if m5_machine.bad_state is yes then
            give back {ok: no, machine: m5_machine, keyboard: m5_machine.keyboard, text: "", reason: "bad_machine_state"}
        end
        set m5_result to keyboard_read_char(m5_machine.keyboard)
        set m5_machine.keyboard to m5_result.keyboard
        give back {ok: m5_result.ok, machine: m5_machine, keyboard: m5_result.keyboard, text: m5_result.text, reason: m5_result.reason}
    end
    to keyboard_machine_read_line(m6_machine)
        set m6_machine to pk_machine_sane(m6_machine)
        if m6_machine.bad_state is yes then
            give back {ok: no, machine: m6_machine, keyboard: m6_machine.keyboard, text: "", truncated: no, reason: "bad_machine_state"}
        end
        set m6_result to keyboard_read_line(m6_machine.keyboard)
        set m6_machine.keyboard to m6_result.keyboard
        give back {ok: m6_result.ok, machine: m6_machine, keyboard: m6_result.keyboard, text: m6_result.text, truncated: m6_result.truncated, reason: m6_result.reason}
    end
    to keyboard_machine_flush(m7_machine)
        set m7_machine to pk_machine_sane(m7_machine)
        if m7_machine.bad_state is yes then
            give back {ok: no, machine: m7_machine, keyboard: m7_machine.keyboard, reason: "bad_machine_state"}
        end
        set m7_machine.keyboard to keyboard_flush(m7_machine.keyboard)
        give back {ok: yes, machine: m7_machine, keyboard: m7_machine.keyboard, reason: "ok"}
    end
    to keyboard_machine_stats(m8_machine)
        set m8_machine to pk_machine_sane(m8_machine)
        give back {kind: m8_machine.kind, irq: m8_machine.irq, vector: m8_machine.vector, mouse_irq: m8_machine.mouse_irq, irqs: m8_machine.irqs, handled: m8_machine.handled, bad_state: m8_machine.bad_state, keyboard: keyboard_stats(m8_machine.keyboard)}
    end
end
