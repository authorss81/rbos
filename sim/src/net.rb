module SimNet
    constant ARP_ENTRIES to 8
    constant UDP_DGRAM_MAX to 1472
    constant UDP_QUEUE_DEPTH to 4
    constant TCP_RX_MAX to 1024
    constant TCP_MAX_SOCKETS to 8
    constant UDP_MAX_SOCKETS to 4

    constant TCP_FIN to 1
    constant TCP_SYN to 2
    constant TCP_RST to 4
    constant TCP_PSH to 8
    constant TCP_ACK to 16

    constant TCP_CLOSED to "closed"
    constant TCP_LISTEN to "listen"
    constant TCP_SYN_SENT to "syn_sent"
    constant TCP_SYN_RECEIVED to "syn_received"
    constant TCP_ESTABLISHED to "established"
    constant TCP_FIN_WAIT_1 to "fin_wait_1"
    constant TCP_FIN_WAIT_2 to "fin_wait_2"
    constant TCP_CLOSE_WAIT to "close_wait"
    constant TCP_CLOSING to "closing"
    constant TCP_LAST_ACK to "last_ack"
    constant TCP_TIME_WAIT to "time_wait"

    to list_set(l1_items, l1_index, l1_value)
        set l1_out to []
        set l1_i to 0
        for each l1_item in l1_items
            if l1_i is l1_index then
                set l1_out to push(l1_out, l1_value)
            else
                set l1_out to push(l1_out, l1_item)
            end
            set l1_i to l1_i + 1
        end
        give back l1_out
    end

    to list_remove_at(l2_items, l2_index)
        set l2_out to []
        set l2_i to 0
        for each l2_item in l2_items
            if l2_i is not l2_index then
                set l2_out to push(l2_out, l2_item)
            end
            set l2_i to l2_i + 1
        end
        give back l2_out
    end

    to contains(l3_items, l3_value)
        for each l3_item in l3_items
            if l3_item is l3_value then
                give back yes
            end
        end
        give back no
    end

    to has_flag(l4_flags, l4_bit)
        give back floor(l4_flags / l4_bit) mod 2
    end

    to ipv4(i1_a, i1_b, i1_c, i1_d)
        give back i1_a * 16777216 + i1_b * 65536 + i1_c * 256 + i1_d
    end

    to ip_destination_ok_broadcast(i2_local, i2_loopback, i2_broadcast, i2_dst)
        if i2_dst is i2_local then
            give back yes
        end
        if i2_dst is i2_loopback then
            give back yes
        end
        if i2_dst is 4294967295 then
            give back yes
        end
        if i2_broadcast is not 0 and i2_dst is i2_broadcast then
            give back yes
        end
        give back no
    end

    to ip_destination_ok(i2_local, i2_loopback, i2_dst)
        give back ip_destination_ok_broadcast(i2_local, i2_loopback, 0, i2_dst)
    end

    to ip_fragment_reject(i3_flags_frag)
        if i3_flags_frag mod 16384 is not 0 then
            give back yes
        end
        give back no
    end

    to arp_new(a1_entries)
        set a1_limit to a1_entries
        if a1_limit <= 0 then
            set a1_limit to ARP_ENTRIES
        end
        give back {kind: "arp", limit: a1_limit, entries: [], evictions: 0}
    end

    to arp_add(a2_arp, a2_ip, a2_mac)
        set a2_i to 0
        for each a2_entry in a2_arp.entries
            if a2_entry.ip is a2_ip then
                set a2_arp.entries to list_set(a2_arp.entries, a2_i, {ip: a2_ip, mac: a2_mac})
                give back a2_arp
            end
            set a2_i to a2_i + 1
        end
        if length(a2_arp.entries) >= a2_arp.limit then
            set a2_arp.entries to list_remove_at(a2_arp.entries, 0)
            set a2_arp.evictions to a2_arp.evictions + 1
        end
        set a2_arp.entries to push(a2_arp.entries, {ip: a2_ip, mac: a2_mac})
        give back a2_arp
    end

    to arp_lookup(a3_arp, a3_ip)
        for each a3_entry in a3_arp.entries
            if a3_entry.ip is a3_ip then
                give back a3_entry.mac
            end
        end
        give back nothing
    end

    to udp_new(u1_port)
        give back {
            kind: "udp",
            bound: no,
            port: u1_port,
            queue: [],
            depth: UDP_QUEUE_DEPTH,
            dropped: 0,
            truncated: 0,
            received: 0
        }
    end

    to udp_bind(u2_sock, u2_port, u2_taken)
        if u2_sock.bound is yes then
            give back {ok: no, sock: u2_sock, reason: "already_bound"}
        end
        if u2_port <= 0 or u2_port > 65535 then
            give back {ok: no, sock: u2_sock, reason: "bad_port"}
        end
        if contains(u2_taken, u2_port) is yes then
            give back {ok: no, sock: u2_sock, reason: "addr_in_use"}
        end
        set u2_sock.bound to yes
        set u2_sock.port to u2_port
        give back {ok: yes, sock: u2_sock, reason: "ok"}
    end

    to udp_input(u3_sock, u3_data, u3_max)
        if u3_sock.bound is no then
            set u3_sock.dropped to u3_sock.dropped + 1
            give back {ok: no, sock: u3_sock, reason: "unbound"}
        end
        if length(u3_data) > u3_max then
            set u3_sock.dropped to u3_sock.dropped + 1
            set u3_sock.truncated to u3_sock.truncated + 1
            give back {ok: no, sock: u3_sock, reason: "too_large"}
        end
        if length(u3_sock.queue) >= u3_sock.depth then
            set u3_sock.queue to list_remove_at(u3_sock.queue, 0)
            set u3_sock.dropped to u3_sock.dropped + 1
        end
        set u3_sock.queue to push(u3_sock.queue, {data: u3_data, length: length(u3_data)})
        set u3_sock.received to u3_sock.received + 1
        give back {ok: yes, sock: u3_sock, reason: "ok"}
    end

    to udp_recvfrom(u4_sock)
        if length(u4_sock.queue) is 0 then
            give back {ok: no, sock: u4_sock, data: "", length: 0, reason: "empty"}
        end
        set u4_entry to u4_sock.queue[0]
        set u4_sock.queue to list_remove_at(u4_sock.queue, 0)
        give back {
            ok: yes,
            sock: u4_sock,
            data: u4_entry.data,
            length: u4_entry.length,
            reason: "ok"
        }
    end

    to tcp_new(t1_iss)
        give back {
            kind: "tcp",
            state: TCP_CLOSED,
            local_ip: 0,
            remote_ip: 0,
            local_port: 0,
            remote_port: 0,
            iss: t1_iss,
            irs: 0,
            snd_nxt: t1_iss,
            snd_una: t1_iss,
            rcv_nxt: 0,
            snd_wnd: TCP_RX_MAX,
            rcv_wnd: TCP_RX_MAX,
            rx: "",
            peer_closed: no,
            reset: no,
            tx_count: 0,
            synack_resends: 0,
            retransmits: 0,
            errors: 0
        }
    end

    to tcp_state(t2_sock)
        give back t2_sock.state
    end

    to tcp_listen(t3_sock, t3_port, t3_taken)
        if t3_sock.state is not TCP_CLOSED then
            give back {ok: no, sock: t3_sock, reason: "bad_state"}
        end
        if t3_port <= 0 or t3_port > 65535 then
            give back {ok: no, sock: t3_sock, reason: "bad_port"}
        end
        if contains(t3_taken, t3_port) is yes then
            give back {ok: no, sock: t3_sock, reason: "addr_in_use"}
        end
        set t3_sock.local_port to t3_port
        set t3_sock.state to TCP_LISTEN
        give back {ok: yes, sock: t3_sock, reason: "ok"}
    end

    to tcp_connect(t4_sock, t4_ip, t4_port)
        if t4_sock.state is not TCP_CLOSED then
            give back {ok: no, sock: t4_sock, reason: "bad_state"}
        end
        if t4_port <= 0 or t4_port > 65535 then
            give back {ok: no, sock: t4_sock, reason: "bad_port"}
        end
        set t4_sock.remote_ip to t4_ip
        set t4_sock.remote_port to t4_port
        set t4_sock.snd_nxt to t4_sock.iss
        set t4_sock.snd_una to t4_sock.iss
        set t4_sock.rcv_nxt to 0
        set t4_sock.state to TCP_SYN_SENT
        set t4_sock.tx_count to t4_sock.tx_count + 1
        give back {ok: yes, sock: t4_sock, reason: "ok"}
    end

    to tcp_recv(t5_sock)
        if t5_sock.reset is yes then
            give back {ok: no, sock: t5_sock, data: "", length: 0, eof: no, reason: "reset"}
        end
        if length(t5_sock.rx) > 0 then
            set t5_data to t5_sock.rx
            set t5_sock.rx to ""
            set t5_sock.rcv_wnd to TCP_RX_MAX
            give back {
                ok: yes,
                sock: t5_sock,
                data: t5_data,
                length: length(t5_data),
                eof: no,
                reason: "ok"
            }
        end
        if t5_sock.peer_closed is yes then
            give back {ok: yes, sock: t5_sock, data: "", length: 0, eof: yes, reason: "eof"}
        end
        give back {ok: yes, sock: t5_sock, data: "", length: 0, eof: no, reason: "empty"}
    end

    to tcp_close(t6_sock)
        if t6_sock.state is TCP_CLOSED then
            give back {ok: yes, sock: t6_sock, reason: "ok"}
        end
        if t6_sock.state is TCP_LISTEN then
            set t6_sock.state to TCP_CLOSED
            give back {ok: yes, sock: t6_sock, reason: "ok"}
        end
        if t6_sock.state is TCP_SYN_SENT then
            set t6_sock.state to TCP_CLOSED
            give back {ok: yes, sock: t6_sock, reason: "ok"}
        end
        if t6_sock.state is TCP_SYN_RECEIVED then
            set t6_sock.tx_count to t6_sock.tx_count + 1
            set t6_sock.state to TCP_CLOSED
            give back {ok: yes, sock: t6_sock, reason: "ok"}
        end
        if t6_sock.state is TCP_ESTABLISHED then
            set t6_sock.snd_nxt to t6_sock.snd_nxt + 1
            set t6_sock.tx_count to t6_sock.tx_count + 1
            set t6_sock.state to TCP_FIN_WAIT_1
            give back {ok: yes, sock: t6_sock, reason: "ok"}
        end
        if t6_sock.state is TCP_CLOSE_WAIT then
            set t6_sock.snd_nxt to t6_sock.snd_nxt + 1
            set t6_sock.tx_count to t6_sock.tx_count + 1
            set t6_sock.state to TCP_LAST_ACK
            give back {ok: yes, sock: t6_sock, reason: "ok"}
        end
        if t6_sock.state is TCP_TIME_WAIT then
            set t6_sock.state to TCP_CLOSED
            give back {ok: yes, sock: t6_sock, reason: "ok"}
        end
        give back {ok: yes, sock: t6_sock, reason: "ok"}
    end

    to tcp_input(t7_sock, t7_src_ip, t7_dst_ip, t7_src_port, t7_dst_port, t7_seq, t7_ack, t7_flags, t7_payload)
        if t7_sock.state is TCP_LISTEN then
            if has_flag(t7_flags, TCP_SYN) is 1 and has_flag(t7_flags, TCP_ACK) is 0 then
                set t7_child to tcp_new(t7_sock.iss + 1)
                set t7_child.local_ip to t7_dst_ip
                set t7_child.remote_ip to t7_src_ip
                set t7_child.local_port to t7_dst_port
                set t7_child.remote_port to t7_src_port
                set t7_child.irs to t7_seq
                set t7_child.rcv_nxt to t7_seq + 1
                set t7_child.state to TCP_SYN_RECEIVED
                set t7_child.tx_count to 1
                give back {ok: yes, sock: t7_sock, child: t7_child, reason: "syn_received"}
            end
            give back {ok: no, sock: t7_sock, child: nothing, reason: "not_syn"}
        end

        if has_flag(t7_flags, TCP_RST) is 1 then
            if t7_sock.state is TCP_CLOSED then
                give back {ok: no, sock: t7_sock, child: nothing, reason: "closed"}
            end
            if t7_sock.state is TCP_SYN_SENT then
                if has_flag(t7_flags, TCP_ACK) is 1 and t7_ack is t7_sock.iss + 1 then
                    set t7_sock.reset to yes
                    set t7_sock.state to TCP_CLOSED
                    give back {ok: yes, sock: t7_sock, child: nothing, reason: "reset"}
                end
                give back {ok: no, sock: t7_sock, child: nothing, reason: "bad_rst"}
            end
            set t7_rst_offset to t7_seq - t7_sock.rcv_nxt
            if t7_rst_offset < 0 or t7_rst_offset >= TCP_RX_MAX then
                give back {ok: no, sock: t7_sock, child: nothing, reason: "bad_rst"}
            end
            set t7_sock.reset to yes
            set t7_sock.state to TCP_CLOSED
            give back {ok: yes, sock: t7_sock, child: nothing, reason: "reset"}
        end

        if has_flag(t7_flags, TCP_SYN) is 1 then
            if has_flag(t7_flags, TCP_ACK) is 1 then
                if t7_sock.state is not TCP_SYN_SENT then
                    give back {ok: no, sock: t7_sock, child: nothing, reason: "unexpected_synack"}
                end
                if t7_ack is not t7_sock.iss + 1 then
                    give back {ok: no, sock: t7_sock, child: nothing, reason: "bad_ack"}
                end
                set t7_sock.irs to t7_seq
                set t7_sock.rcv_nxt to t7_seq + 1
                set t7_sock.snd_una to t7_ack
                set t7_sock.snd_nxt to t7_ack
                set t7_sock.state to TCP_ESTABLISHED
                set t7_sock.tx_count to t7_sock.tx_count + 1
                give back {ok: yes, sock: t7_sock, child: nothing, reason: "established"}
            end
            if t7_sock.state is TCP_SYN_RECEIVED then
                set t7_sock.synack_resends to t7_sock.synack_resends + 1
                set t7_sock.tx_count to t7_sock.tx_count + 1
                give back {ok: yes, sock: t7_sock, child: nothing, reason: "synack_resend"}
            end
            give back {ok: no, sock: t7_sock, child: nothing, reason: "duplicate_syn"}
        end

        if has_flag(t7_flags, TCP_ACK) is 0 then
            give back {ok: no, sock: t7_sock, child: nothing, reason: "no_ack"}
        end

        if t7_sock.state is TCP_SYN_RECEIVED then
            if t7_ack is not t7_sock.iss + 1 then
                give back {ok: no, sock: t7_sock, child: nothing, reason: "bad_ack"}
            end
            set t7_sock.snd_una to t7_ack
            set t7_sock.snd_nxt to t7_ack
            set t7_sock.state to TCP_ESTABLISHED
        else
            if t7_sock.state is TCP_SYN_SENT then
                give back {ok: no, sock: t7_sock, child: nothing, reason: "early_ack"}
            end
            if t7_sock.state is TCP_CLOSED then
                give back {ok: no, sock: t7_sock, child: nothing, reason: "closed"}
            end
            if t7_ack < t7_sock.snd_una then
                give back {ok: no, sock: t7_sock, child: nothing, reason: "stale_ack"}
            end
            if t7_ack > t7_sock.snd_nxt then
                give back {ok: no, sock: t7_sock, child: nothing, reason: "ack_beyond"}
            end
            set t7_sock.snd_una to t7_ack
            if t7_sock.state is TCP_FIN_WAIT_1 and t7_sock.snd_una is t7_sock.snd_nxt then
                if t7_sock.peer_closed is yes then
                    set t7_sock.state to TCP_TIME_WAIT
                else
                    set t7_sock.state to TCP_FIN_WAIT_2
                end
            end
            if t7_sock.state is TCP_CLOSING and t7_sock.snd_una is t7_sock.snd_nxt then
                set t7_sock.state to TCP_TIME_WAIT
            end
            if t7_sock.state is TCP_LAST_ACK and t7_sock.snd_una is t7_sock.snd_nxt then
                set t7_sock.state to TCP_CLOSED
            end
        end

        if t7_sock.state is TCP_TIME_WAIT and length(t7_payload) > 0 then
            set t7_sock.tx_count to t7_sock.tx_count + 1
            give back {ok: no, sock: t7_sock, child: nothing, reason: "time_wait"}
        end

        if length(t7_payload) > 0 then
            if t7_seq is t7_sock.rcv_nxt then
                set t7_space to TCP_RX_MAX - length(t7_sock.rx)
                set t7_copied to length(t7_payload)
                if t7_copied > t7_space then
                    set t7_copied to t7_space
                end
                if t7_copied > 0 then
                    set t7_sock.rx to t7_sock.rx + text.slice(t7_payload, 0, t7_copied)
                end
                set t7_sock.rcv_nxt to t7_sock.rcv_nxt + t7_copied
                set t7_sock.rcv_wnd to TCP_RX_MAX - length(t7_sock.rx)
                set t7_sock.tx_count to t7_sock.tx_count + 1
            else
                set t7_sock.tx_count to t7_sock.tx_count + 1
                give back {ok: no, sock: t7_sock, child: nothing, reason: "out_of_order_data"}
            end
        end

        if has_flag(t7_flags, TCP_FIN) is 1 then
            if t7_seq + length(t7_payload) is t7_sock.rcv_nxt then
                set t7_sock.rcv_nxt to t7_sock.rcv_nxt + 1
                set t7_sock.peer_closed to yes
                set t7_sock.tx_count to t7_sock.tx_count + 1
                if t7_sock.state is TCP_ESTABLISHED then
                    set t7_sock.state to TCP_CLOSE_WAIT
                end
                if t7_sock.state is TCP_FIN_WAIT_1 then
                    if t7_sock.snd_una is t7_sock.snd_nxt then
                        set t7_sock.state to TCP_TIME_WAIT
                    else
                        set t7_sock.state to TCP_CLOSING
                    end
                end
                if t7_sock.state is TCP_FIN_WAIT_2 then
                    set t7_sock.state to TCP_TIME_WAIT
                end
            else
                set t7_sock.tx_count to t7_sock.tx_count + 1
                give back {ok: no, sock: t7_sock, child: nothing, reason: "out_of_order_fin"}
            end
        end

        give back {ok: yes, sock: t7_sock, child: nothing, reason: "ok"}
    end

    export all
end
