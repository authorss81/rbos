test "net: ARP cache stores entries, refreshes and evicts the oldest"
    import SimNet
    set arp to SimNet.arp_new(4)
    expect arp.kind to be "arp"
    expect arp.limit to be 4
    expect arp.evictions to be 0

    set arp to SimNet.arp_add(arp, SimNet.ipv4(10, 0, 2, 1), "aa:00:00:00:00:01")
    set arp to SimNet.arp_add(arp, SimNet.ipv4(10, 0, 2, 2), "aa:00:00:00:00:02")
    set arp to SimNet.arp_add(arp, SimNet.ipv4(10, 0, 2, 3), "aa:00:00:00:00:03")
    set arp to SimNet.arp_add(arp, SimNet.ipv4(10, 0, 2, 4), "aa:00:00:00:00:04")
    expect length(arp.entries) to be 4
    expect SimNet.arp_lookup(arp, SimNet.ipv4(10, 0, 2, 3)) to be "aa:00:00:00:00:03"

    set arp to SimNet.arp_add(arp, SimNet.ipv4(10, 0, 2, 3), "aa:00:00:00:00:33")
    expect length(arp.entries) to be 4
    expect SimNet.arp_lookup(arp, SimNet.ipv4(10, 0, 2, 3)) to be "aa:00:00:00:00:33"
    expect arp.evictions to be 0

    set arp to SimNet.arp_add(arp, SimNet.ipv4(10, 0, 2, 5), "aa:00:00:00:00:05")
    expect length(arp.entries) to be 4
    expect arp.evictions to be 1
    expect SimNet.arp_lookup(arp, SimNet.ipv4(10, 0, 2, 1)) to be nothing
    expect SimNet.arp_lookup(arp, SimNet.ipv4(10, 0, 2, 5)) to be "aa:00:00:00:00:05"
    expect SimNet.arp_lookup(arp, SimNet.ipv4(10, 0, 2, 99)) to be nothing
end

test "net: IPv4 destination filtering and fragment rejection mirror the kernel"
    import SimNet
    set local to SimNet.ipv4(10, 0, 2, 15)
    set loopback to SimNet.ipv4(127, 0, 0, 1)
    set broadcast to SimNet.ipv4(10, 0, 2, 255)
    expect SimNet.ip_destination_ok(local, loopback, local) to be yes
    expect SimNet.ip_destination_ok(local, loopback, loopback) to be yes
    expect SimNet.ip_destination_ok(local, loopback, 4294967295) to be yes
    expect SimNet.ip_destination_ok(local, loopback, SimNet.ipv4(192, 0, 2, 1)) to be no
    expect SimNet.ip_destination_ok_broadcast(local, loopback, broadcast, local) to be yes
    expect SimNet.ip_destination_ok_broadcast(local, loopback, broadcast, broadcast) to be yes
    expect SimNet.ip_destination_ok_broadcast(local, loopback, broadcast, 4294967295) to be yes
    expect SimNet.ip_destination_ok_broadcast(local, loopback, broadcast, SimNet.ipv4(10, 0, 3, 255)) to be no
    expect SimNet.ip_fragment_reject(0) to be no
    expect SimNet.ip_fragment_reject(8192) to be yes
    expect SimNet.ip_fragment_reject(16383) to be yes
end

test "net: UDP bind conflicts, MTU boundaries and zero-length datagrams"
    import SimNet
    set udp_max to 1472
    set sock to SimNet.udp_new(0)
    expect sock.bound to be no
    set bound to SimNet.udp_bind(sock, 9000, [])
    expect bound.ok to be yes
    expect bound.sock.bound to be yes
    expect bound.sock.port to be 9000

    set again to SimNet.udp_bind(bound.sock, 9001, [])
    expect again.ok to be no
    expect again.reason to be "already_bound"

    set other to SimNet.udp_new(0)
    set conflict to SimNet.udp_bind(other, 9000, [9000])
    expect conflict.ok to be no
    expect conflict.reason to be "addr_in_use"

    set big to ""
    repeat 1472 times
        set big to big + "x"
    end
    set accepted to SimNet.udp_input(bound.sock, big, udp_max)
    expect accepted.ok to be yes
    set received to SimNet.udp_recvfrom(accepted.sock)
    expect received.ok to be yes
    expect received.length to be 1472
    expect length(received.data) to be 1472

    set oversized to big + "x"
    set dropped to SimNet.udp_input(received.sock, oversized, udp_max)
    expect dropped.ok to be no
    expect dropped.reason to be "too_large"
    expect dropped.sock.dropped to be 1
    expect dropped.sock.truncated to be 1

    set zero to SimNet.udp_input(dropped.sock, "", udp_max)
    expect zero.ok to be yes
    set zero_recv to SimNet.udp_recvfrom(zero.sock)
    expect zero_recv.ok to be yes
    expect zero_recv.length to be 0
    expect zero_recv.data to be ""
    set empty to SimNet.udp_recvfrom(zero_recv.sock)
    expect empty.ok to be no
    expect empty.reason to be "empty"

    set zero_port to SimNet.udp_bind(SimNet.udp_new(0), 0, [])
    expect zero_port.ok to be no
    expect zero_port.reason to be "bad_port"
    set max_port to SimNet.udp_bind(SimNet.udp_new(0), 65535, [])
    expect max_port.ok to be yes
    set over_port to SimNet.udp_bind(SimNet.udp_new(0), 65536, [])
    expect over_port.ok to be no
    expect over_port.reason to be "bad_port"

    set overflow to SimNet.udp_new(0)
    set overflow_bound to SimNet.udp_bind(overflow, 9100, [])
    set q1 to SimNet.udp_input(overflow_bound.sock, "0", udp_max)
    set q2 to SimNet.udp_input(q1.sock, "1", udp_max)
    set q3 to SimNet.udp_input(q2.sock, "2", udp_max)
    set q4 to SimNet.udp_input(q3.sock, "3", udp_max)
    set q5 to SimNet.udp_input(q4.sock, "4", udp_max)
    expect q5.ok to be yes
    expect length(q5.sock.queue) to be 4
    expect q5.sock.dropped to be 1
    set d1 to SimNet.udp_recvfrom(q5.sock)
    expect d1.data to be "1"
    set d2 to SimNet.udp_recvfrom(d1.sock)
    expect d2.data to be "2"
    set d3 to SimNet.udp_recvfrom(d2.sock)
    expect d3.data to be "3"
    set d4 to SimNet.udp_recvfrom(d3.sock)
    expect d4.data to be "4"
    set d5 to SimNet.udp_recvfrom(d4.sock)
    expect d5.ok to be no
    expect d5.reason to be "empty"
end

test "net: TCP handshake rejects malformed SYN-ACK and out-of-window ACKs"
    import SimNet
    set tcp_syn to 2
    set tcp_ack to 16
    set loopback to SimNet.ipv4(127, 0, 0, 1)
    set client to SimNet.tcp_new(1000)
    set connected to SimNet.tcp_connect(client, loopback, 8080)
    expect connected.ok to be yes
    expect connected.sock.state to be "syn_sent"
    expect connected.sock.tx_count to be 1
    set client to connected.sock

    set bad to SimNet.tcp_input(client, loopback, loopback, 8080, 0, 5000, 1002, tcp_syn + tcp_ack, "")
    expect bad.ok to be no
    expect bad.reason to be "bad_ack"
    expect bad.sock.state to be "syn_sent"

    set early to SimNet.tcp_input(bad.sock, loopback, loopback, 8080, 0, 5001, 1001, tcp_ack, "")
    expect early.ok to be no
    expect early.reason to be "early_ack"
    expect early.sock.state to be "syn_sent"

    set good to SimNet.tcp_input(early.sock, loopback, loopback, 8080, 0, 5000, 1001, tcp_syn + tcp_ack, "")
    expect good.ok to be yes
    expect good.sock.state to be "established"
    expect good.sock.rcv_nxt to be 5001
    expect good.sock.snd_una to be 1001

    set beyond to SimNet.tcp_input(good.sock, loopback, loopback, 8080, 0, 5001, 1200, tcp_ack, "")
    expect beyond.ok to be no
    expect beyond.reason to be "ack_beyond"
    expect beyond.sock.snd_una to be 1001

    set stale to SimNet.tcp_input(beyond.sock, loopback, loopback, 8080, 0, 5001, 1000, tcp_ack, "")
    expect stale.ok to be no
    expect stale.reason to be "stale_ack"
    expect stale.sock.snd_una to be 1001
end

test "net: TCP SYN_RECEIVED re-emits SYN-ACK and validates the final ACK"
    import SimNet
    set tcp_syn to 2
    set tcp_ack to 16
    set loopback to SimNet.ipv4(127, 0, 0, 1)
    set listener to SimNet.tcp_new(5000)
    set listening to SimNet.tcp_listen(listener, 8080, [])
    expect listening.ok to be yes
    expect listening.sock.state to be "listen"
    set listener to listening.sock

    set syn to SimNet.tcp_input(listener, loopback, loopback, 40000, 8080, 7000, 0, tcp_syn, "")
    expect syn.ok to be yes
    expect syn.reason to be "syn_received"
    expect syn.child.state to be "syn_received"
    expect syn.child.rcv_nxt to be 7001
    set child to syn.child

    set duplicate to SimNet.tcp_input(child, loopback, loopback, 40000, 8080, 7000, 0, tcp_syn, "")
    expect duplicate.ok to be yes
    expect duplicate.reason to be "synack_resend"
    expect duplicate.sock.synack_resends to be 1
    expect duplicate.sock.tx_count to be 2

    set bad_ack to SimNet.tcp_input(duplicate.sock, loopback, loopback, 40000, 8080, 7001, 9000, tcp_ack, "")
    expect bad_ack.ok to be no
    expect bad_ack.reason to be "bad_ack"
    expect bad_ack.sock.state to be "syn_received"

    set established to SimNet.tcp_input(bad_ack.sock, loopback, loopback, 40000, 8080, 7001, bad_ack.sock.iss + 1, tcp_ack, "")
    expect established.ok to be yes
    expect established.sock.state to be "established"
end

test "net: TCP close rejects duplicate listeners and handles every state"
    import SimNet
    set tcp_syn to 2
    set tcp_ack to 16
    set tcp_fin to 1
    set loopback to SimNet.ipv4(127, 0, 0, 1)
    set first to SimNet.tcp_new(1)
    set listen_first to SimNet.tcp_listen(first, 8080, [])
    expect listen_first.ok to be yes

    set second to SimNet.tcp_new(2)
    set conflict to SimNet.tcp_listen(second, 8080, [8080])
    expect conflict.ok to be no
    expect conflict.reason to be "addr_in_use"

    set relisten to SimNet.tcp_listen(listen_first.sock, 8081, [])
    expect relisten.ok to be no
    expect relisten.reason to be "bad_state"

    set closed_listen to SimNet.tcp_close(listen_first.sock)
    expect closed_listen.ok to be yes
    expect closed_listen.sock.state to be "closed"

    set relisten_after_close to SimNet.tcp_listen(SimNet.tcp_new(99), 8080, [])
    expect relisten_after_close.ok to be yes
    expect relisten_after_close.sock.state to be "listen"

    set zero_listen to SimNet.tcp_listen(SimNet.tcp_new(10), 0, [])
    expect zero_listen.ok to be no
    expect zero_listen.reason to be "bad_port"
    set one_listen to SimNet.tcp_listen(SimNet.tcp_new(16), 1, [])
    expect one_listen.ok to be yes
    set max_listen to SimNet.tcp_listen(SimNet.tcp_new(11), 65535, [])
    expect max_listen.ok to be yes
    set over_listen to SimNet.tcp_listen(SimNet.tcp_new(12), 65536, [])
    expect over_listen.ok to be no
    expect over_listen.reason to be "bad_port"
    set zero_connect to SimNet.tcp_connect(SimNet.tcp_new(13), loopback, 0)
    expect zero_connect.ok to be no
    expect zero_connect.reason to be "bad_port"
    set one_connect to SimNet.tcp_connect(SimNet.tcp_new(17), loopback, 1)
    expect one_connect.ok to be yes
    set over_connect to SimNet.tcp_connect(SimNet.tcp_new(14), loopback, 65536)
    expect over_connect.ok to be no
    expect over_connect.reason to be "bad_port"
    set max_connect to SimNet.tcp_connect(SimNet.tcp_new(15), loopback, 65535)
    expect max_connect.ok to be yes

    set client to SimNet.tcp_new(1000)
    set connected to SimNet.tcp_connect(client, loopback, 8080)
    set client to connected.sock
    set established to SimNet.tcp_input(client, loopback, loopback, 8080, 0, 5000, 1001, tcp_syn + tcp_ack, "")
    expect established.sock.state to be "established"

    set closing to SimNet.tcp_close(established.sock)
    expect closing.ok to be yes
    expect closing.sock.state to be "fin_wait_1"

    set peer_fin to SimNet.tcp_input(closing.sock, loopback, loopback, 8080, 0, 5001, closing.sock.snd_nxt, tcp_fin + tcp_ack, "")
    expect peer_fin.ok to be yes
    expect peer_fin.sock.state to be "time_wait"

    set time_wait_close to SimNet.tcp_close(peer_fin.sock)
    expect time_wait_close.sock.state to be "closed"
end

test "net: TCP out-of-order FIN does not change state and EOF is clean"
    import SimNet
    set tcp_syn to 2
    set tcp_ack to 16
    set tcp_fin to 1
    set loopback to SimNet.ipv4(127, 0, 0, 1)
    set client to SimNet.tcp_new(2000)
    set connected to SimNet.tcp_connect(client, loopback, 8080)
    set client to connected.sock
    set established to SimNet.tcp_input(client, loopback, loopback, 8080, 0, 6000, 2001, tcp_syn + tcp_ack, "")
    set client to established.sock
    expect client.state to be "established"

    set out_of_order to SimNet.tcp_input(client, loopback, loopback, 8080, 0, 6101, client.snd_nxt, tcp_fin + tcp_ack, "")
    expect out_of_order.ok to be no
    expect out_of_order.reason to be "out_of_order_fin"
    expect out_of_order.sock.state to be "established"
    expect out_of_order.sock.peer_closed to be no

    set in_order to SimNet.tcp_input(out_of_order.sock, loopback, loopback, 8080, 0, 6001, out_of_order.sock.snd_nxt, tcp_fin + tcp_ack, "")
    expect in_order.ok to be yes
    expect in_order.sock.state to be "close_wait"
    expect in_order.sock.peer_closed to be yes

    set eof to SimNet.tcp_recv(in_order.sock)
    expect eof.ok to be yes
    expect eof.eof to be yes
    expect eof.length to be 0

    set closing to SimNet.tcp_close(eof.sock)
    expect closing.sock.state to be "last_ack"
    set finished to SimNet.tcp_input(closing.sock, loopback, loopback, 8080, 0, closing.sock.rcv_nxt, closing.sock.snd_nxt, tcp_ack, "")
    expect finished.sock.state to be "closed"
end

test "net: TCP RST and SYN_RECEIVED close abandon the socket"
    import SimNet
    set tcp_syn to 2
    set tcp_ack to 16
    set tcp_rst to 4
    set loopback to SimNet.ipv4(127, 0, 0, 1)
    set client to SimNet.tcp_new(3000)
    set connected to SimNet.tcp_connect(client, loopback, 8080)
    set client to connected.sock
    set established to SimNet.tcp_input(client, loopback, loopback, 8080, 0, 7000, 3001, tcp_syn + tcp_ack, "")
    set reset to SimNet.tcp_input(established.sock, loopback, loopback, 8080, 0, 7001, established.sock.snd_nxt, tcp_rst, "")
    expect reset.ok to be yes
    expect reset.sock.state to be "closed"
    expect reset.sock.reset to be yes
    set recv to SimNet.tcp_recv(reset.sock)
    expect recv.ok to be no
    expect recv.reason to be "reset"

    set listener to SimNet.tcp_new(4000)
    set listening to SimNet.tcp_listen(listener, 9090, [])
    set syn to SimNet.tcp_input(listening.sock, loopback, loopback, 41000, 9090, 8000, 0, tcp_syn, "")
    expect syn.child.state to be "syn_received"
    set closed to SimNet.tcp_close(syn.child)
    expect closed.ok to be yes
    expect closed.sock.state to be "closed"
    expect closed.sock.tx_count to be 2
end

test "net: TCP closed and TIME_WAIT sockets reject payload"
    import SimNet
    set tcp_syn to 2
    set tcp_ack to 16
    set tcp_fin to 1
    set tcp_rst to 4
    set loopback to SimNet.ipv4(127, 0, 0, 1)

    set client to SimNet.tcp_new(3400)
    set connected to SimNet.tcp_connect(client, loopback, 8090)
    set client to connected.sock
    set established to SimNet.tcp_input(client, loopback, loopback, 8090, 0, 7000, 3401, tcp_syn + tcp_ack, "")
    set client to established.sock
    expect client.state to be "established"

    set reset to SimNet.tcp_input(client, loopback, loopback, 8090, 0, client.rcv_nxt, client.snd_nxt, tcp_rst, "")
    expect reset.sock.state to be "closed"
    expect reset.sock.reset to be yes

    set closed_data to SimNet.tcp_input(reset.sock, loopback, loopback, 8090, 0, reset.sock.rcv_nxt, reset.sock.snd_nxt, tcp_ack, "data")
    expect closed_data.ok to be no
    expect closed_data.reason to be "closed"
    expect closed_data.sock.rx to be ""
    expect closed_data.sock.rcv_nxt to be 7001

    set wait_client to SimNet.tcp_new(3500)
    set wait_connected to SimNet.tcp_connect(wait_client, loopback, 8091)
    set wait_client to wait_connected.sock
    set wait_established to SimNet.tcp_input(wait_client, loopback, loopback, 8091, 0, 7100, 3501, tcp_syn + tcp_ack, "")
    set wait_client to wait_established.sock
    set wait_closing to SimNet.tcp_close(wait_client)
    expect wait_closing.sock.state to be "fin_wait_1"

    set wait_fin to SimNet.tcp_input(wait_closing.sock, loopback, loopback, 8091, 0, wait_closing.sock.rcv_nxt, wait_closing.sock.snd_nxt, tcp_fin + tcp_ack, "")
    expect wait_fin.sock.state to be "time_wait"
    set wait_rcv to wait_fin.sock.rcv_nxt

    set wait_data to SimNet.tcp_input(wait_fin.sock, loopback, loopback, 8091, 0, wait_rcv, wait_fin.sock.snd_nxt, tcp_ack, "data")
    expect wait_data.ok to be no
    expect wait_data.reason to be "time_wait"
    expect wait_data.sock.state to be "time_wait"
    expect wait_data.sock.rx to be ""
    expect wait_data.sock.rcv_nxt to be wait_rcv
end

test "net: TCP RST is validated against connection sequence space"
    import SimNet
    set tcp_syn to 2
    set tcp_ack to 16
    set tcp_rst to 4
    set loopback to SimNet.ipv4(127, 0, 0, 1)

    set client to SimNet.tcp_new(3600)
    set connected to SimNet.tcp_connect(client, loopback, 8092)
    set client to connected.sock
    set established to SimNet.tcp_input(client, loopback, loopback, 8092, 0, 7200, 3601, tcp_syn + tcp_ack, "")
    set client to established.sock
    expect client.state to be "established"

    set stale to SimNet.tcp_input(client, loopback, loopback, 8092, 0, client.rcv_nxt - 1, client.snd_nxt, tcp_rst, "")
    expect stale.ok to be no
    expect stale.reason to be "bad_rst"
    expect stale.sock.state to be "established"
    expect stale.sock.reset to be no

    set far to SimNet.tcp_input(stale.sock, loopback, loopback, 8092, 0, stale.sock.rcv_nxt + 1024, stale.sock.snd_nxt, tcp_rst, "")
    expect far.ok to be no
    expect far.reason to be "bad_rst"
    expect far.sock.state to be "established"
    expect far.sock.reset to be no

    set valid to SimNet.tcp_input(far.sock, loopback, loopback, 8092, 0, far.sock.rcv_nxt, far.sock.snd_nxt, tcp_rst, "")
    expect valid.ok to be yes
    expect valid.sock.state to be "closed"
    expect valid.sock.reset to be yes

    set syn_client to SimNet.tcp_new(3700)
    set syn_sent to SimNet.tcp_connect(syn_client, loopback, 8093)
    expect syn_sent.sock.state to be "syn_sent"
    set syn_bad_rst to SimNet.tcp_input(syn_sent.sock, loopback, loopback, 8093, 0, 5000, 3702, tcp_rst + tcp_ack, "")
    expect syn_bad_rst.ok to be no
    expect syn_bad_rst.reason to be "bad_rst"
    expect syn_bad_rst.sock.state to be "syn_sent"
    expect syn_bad_rst.sock.reset to be no
    set syn_good_rst to SimNet.tcp_input(syn_bad_rst.sock, loopback, loopback, 8093, 0, 5000, 3701, tcp_rst + tcp_ack, "")
    expect syn_good_rst.ok to be yes
    expect syn_good_rst.sock.state to be "closed"
    expect syn_good_rst.sock.reset to be yes
end

test "net: TCP receive window tracks buffer occupancy and rejects overflow"
    import SimNet
    set tcp_syn to 2
    set tcp_ack to 16
    set loopback to SimNet.ipv4(127, 0, 0, 1)
    set fill to ""
    repeat 1024 times
        set fill to fill + "A"
    end

    set client to SimNet.tcp_new(3800)
    set connected to SimNet.tcp_connect(client, loopback, 8094)
    set client to connected.sock
    set established to SimNet.tcp_input(client, loopback, loopback, 8094, 0, 7300, 3801, tcp_syn + tcp_ack, "")
    set client to established.sock
    expect client.state to be "established"

    set filled to SimNet.tcp_input(client, loopback, loopback, 8094, 0, client.rcv_nxt, client.snd_nxt, tcp_ack, fill)
    expect filled.ok to be yes
    expect length(filled.sock.rx) to be 1024
    expect filled.sock.rcv_wnd to be 0
    expect filled.sock.rcv_nxt to be 7301 + 1024

    set filled_rcv to filled.sock.rcv_nxt
    set overflow to SimNet.tcp_input(filled.sock, loopback, loopback, 8094, 0, filled_rcv, filled.sock.snd_nxt, tcp_ack, "BBBB")
    expect overflow.ok to be yes
    expect length(overflow.sock.rx) to be 1024
    expect overflow.sock.rcv_nxt to be filled_rcv
    expect overflow.sock.rcv_wnd to be 0

    set drained to SimNet.tcp_recv(overflow.sock)
    expect drained.ok to be yes
    expect drained.length to be 1024
    expect length(drained.sock.rx) to be 0
    expect drained.sock.rcv_wnd to be 1024
end
