#include "net.h"

#include "irq_timer.h"
#include "memutil.h"
#include "serial.h"

struct net_wait_ctx {
    uint32_t ip;
    struct net_tcp_socket *socket;
    struct net_tcp_socket *listener;
    struct net_tcp_socket *result;
};

static int net_selftest_fail(const char *stage)
{
    serial_puts("RBOS_L5_NET_FAIL ");
    serial_puts(stage);
    serial_puts("\n");
    serial_flush();
    return -1;
}

static void net_serial_mac(const uint8_t mac[NET_MAC_LEN])
{
    static const char digits[] = "0123456789abcdef";

    for (uint32_t index = 0; index < NET_MAC_LEN; ++index) {
        if (index != 0u) {
            serial_putc(':');
        }
        serial_putc(digits[(mac[index] >> 4) & 0xFu]);
        serial_putc(digits[mac[index] & 0xFu]);
    }
}

static void net_serial_ip(uint32_t ip)
{
    char text[16];

    net_ipv4_format(ip, text);
    serial_puts(text);
}

static int net_wait_arp(void *context)
{
    struct net_wait_ctx *wait = (struct net_wait_ctx *)context;
    uint8_t mac[NET_MAC_LEN];

    return net_arp_lookup(wait->ip, mac) == 0;
}

static int net_wait_established(void *context)
{
    struct net_wait_ctx *wait = (struct net_wait_ctx *)context;

    return net_tcp_state(wait->socket) == NET_TCP_ESTABLISHED;
}

static int net_wait_accept(void *context)
{
    struct net_wait_ctx *wait = (struct net_wait_ctx *)context;

    wait->result = net_tcp_accept(wait->listener);
    return wait->result != 0;
}

static int net_wait(int (*predicate)(void *), void *context, uint64_t ticks)
{
    uint64_t start = irq_timer_ticks();

    for (uint64_t spin = 0; spin < 20000000ULL; ++spin) {
        net_poll();
        if (predicate(context) != 0) {
            return 0;
        }
        if ((irq_timer_ticks() - start) >= ticks) {
            break;
        }
        __asm__ volatile("pause");
    }

    return -1;
}

static int net_recv_expect(struct net_tcp_socket *socket, const char *expected,
                           uint32_t length, const char *stage)
{
    uint8_t buffer[NET_TCP_RX_MAX];

    for (uint32_t attempt = 0; attempt < 128u; ++attempt) {
        int received;

        net_poll();
        received = net_tcp_recv(socket, buffer, sizeof(buffer));
        if (received > 0) {
            if ((uint32_t)received != length ||
                memcmp(buffer, expected, length) != 0) {
                return net_selftest_fail(stage);
            }
            return received;
        }
        if (received < 0) {
            return net_selftest_fail(stage);
        }
    }

    return net_selftest_fail(stage);
}

static int net_recv_eof(struct net_tcp_socket *socket, const char *stage)
{
    uint8_t buffer[64];

    for (uint32_t attempt = 0; attempt < 128u; ++attempt) {
        int received;

        net_poll();
        received = net_tcp_recv(socket, buffer, sizeof(buffer));
        if (received < 0) {
            return 0;
        }
        if (received > 0) {
            return net_selftest_fail(stage);
        }
    }

    return net_selftest_fail(stage);
}

static int net_test_arp(void)
{
    static const uint8_t cached_mac[NET_MAC_LEN] = {
        0x02, 0x52, 0x42, 0x4F, 0x00, 0x01
    };
    struct net_wait_ctx wait;
    uint8_t mac[NET_MAC_LEN];
    uint32_t probe_ip = net_ipv4_addr(192, 0, 2, 99);

    if (net_arp_add(probe_ip, cached_mac) != 0) {
        return net_selftest_fail("arp_cache_add");
    }
    if (net_arp_lookup(probe_ip, mac) != 0 ||
        memcmp(mac, cached_mac, NET_MAC_LEN) != 0) {
        return net_selftest_fail("arp_cache_lookup");
    }
    serial_puts("RBOS_L5_NET_ARP_CACHE_OK IP=");
    net_serial_ip(probe_ip);
    serial_puts("\n");

    wait.ip = net_gateway_ip();
    wait.socket = 0;
    wait.listener = 0;
    wait.result = 0;
    if (net_arp_request(wait.ip) != 0) {
        return net_selftest_fail("arp_request");
    }
    if (net_wait(net_wait_arp, &wait, 100u) != 0) {
        return net_selftest_fail("arp_reply");
    }
    if (net_arp_lookup(wait.ip, mac) != 0) {
        return net_selftest_fail("arp_reply_lookup");
    }

    serial_puts("RBOS_L5_NET_ARP_LINK_OK IP=");
    net_serial_ip(wait.ip);
    serial_puts(" MAC=");
    net_serial_mac(mac);
    serial_puts("\n");

    return 0;
}

static int net_test_udp(void)
{
    struct net_udp_socket *receiver;
    struct net_udp_socket *sender;
    static const char payload[] = "rbos-udp-loopback";
    uint8_t buffer[NET_UDP_DGRAM_MAX];
    uint32_t from_ip = 0;
    uint16_t from_port = 0;
    int received = 0;
    int result;

    receiver = net_udp_socket_alloc();
    sender = net_udp_socket_alloc();
    if (receiver == 0 || sender == 0) {
        return net_selftest_fail("udp_alloc");
    }
    if (net_udp_bind(receiver, 9000) != 0 ||
        net_udp_bind(sender, 9001) != 0) {
        return net_selftest_fail("udp_bind");
    }

    result = net_udp_sendto(sender, net_ipv4_addr(127, 0, 0, 1), 9000,
                            payload, sizeof(payload) - 1u);
    if (result != (int)(sizeof(payload) - 1u)) {
        return net_selftest_fail("udp_sendto");
    }

    for (uint32_t attempt = 0; attempt < 64u; ++attempt) {
        net_poll();
        received = net_udp_recvfrom(receiver, buffer, sizeof(buffer),
                                    &from_ip, &from_port);
        if (received > 0) {
            break;
        }
    }

    if (received != (int)(sizeof(payload) - 1u) ||
        memcmp(buffer, payload, sizeof(payload) - 1u) != 0 ||
        from_ip != net_ipv4_addr(127, 0, 0, 1) || from_port != 9001u) {
        return net_selftest_fail("udp_recvfrom");
    }

    serial_puts("RBOS_L5_NET_UDP_LOOPBACK_OK PORT=");
    serial_write_hex(9000);
    serial_puts(" LEN=");
    serial_write_hex((uint64_t)received);
    serial_puts(" FROM=");
    net_serial_ip(from_ip);
    serial_puts(":");
    serial_write_hex(from_port);
    serial_puts("\n");

    net_udp_socket_free(sender);
    net_udp_socket_free(receiver);

    return 0;
}

static int net_test_wan_ipv4(void)
{
    struct net_udp_socket *socket;
    static const char payload[] = "rbos-ipv4";
    int result;

    socket = net_udp_socket_alloc();
    if (socket == 0) {
        return net_selftest_fail("ipv4_alloc");
    }
    if (net_udp_bind(socket, 9002) != 0) {
        return net_selftest_fail("ipv4_bind");
    }

    result = net_udp_sendto(socket, net_gateway_ip(), 9, payload,
                            sizeof(payload) - 1u);
    if (result != (int)(sizeof(payload) - 1u)) {
        return net_selftest_fail("ipv4_sendto");
    }

    serial_puts("RBOS_L5_NET_IPV4_TX_OK DST=");
    net_serial_ip(net_gateway_ip());
    serial_puts(" LEN=");
    serial_write_hex((uint64_t)result);
    serial_puts("\n");

    net_udp_socket_free(socket);

    return 0;
}

static int net_test_tcp(void)
{
    struct net_tcp_socket *listener;
    struct net_tcp_socket *client;
    struct net_tcp_socket *server;
    struct net_wait_ctx wait;
    int received;
    int sent;

    listener = net_tcp_socket_alloc();
    client = net_tcp_socket_alloc();
    if (listener == 0 || client == 0) {
        return net_selftest_fail("tcp_alloc");
    }
    if (net_tcp_listen(listener, 8080) != 0) {
        return net_selftest_fail("tcp_listen");
    }
    if (net_tcp_connect(client, net_ipv4_addr(127, 0, 0, 1), 8080) != 0) {
        return net_selftest_fail("tcp_connect");
    }

    wait.ip = 0;
    wait.socket = client;
    wait.listener = listener;
    wait.result = 0;
    if (net_wait(net_wait_established, &wait, 100u) != 0) {
        return net_selftest_fail("tcp_handshake");
    }

    wait.result = 0;
    if (net_wait(net_wait_accept, &wait, 100u) != 0) {
        return net_selftest_fail("tcp_accept");
    }
    server = wait.result;
    if (net_tcp_state(server) != NET_TCP_ESTABLISHED) {
        return net_selftest_fail("tcp_server_state");
    }

    sent = net_tcp_send(client, "ping", 4);
    if (sent != 4) {
        return net_selftest_fail("tcp_client_send");
    }
    received = net_recv_expect(server, "ping", 4, "tcp_server_recv");
    if (received != 4) {
        return -1;
    }

    sent = net_tcp_send(server, "pong", 4);
    if (sent != 4) {
        return net_selftest_fail("tcp_server_send");
    }
    received = net_recv_expect(client, "pong", 4, "tcp_client_recv");
    if (received != 4) {
        return -1;
    }

    if (net_tcp_close(client) != 0) {
        return net_selftest_fail("tcp_client_close");
    }
    if (net_recv_eof(server, "tcp_server_eof") != 0) {
        return -1;
    }

    if (net_tcp_close(server) != 0) {
        return net_selftest_fail("tcp_server_close");
    }
    for (uint32_t attempt = 0; attempt < 16u; ++attempt) {
        net_poll();
    }

    serial_puts("RBOS_L5_NET_TCP_LOOPBACK_OK PORT=");
    serial_write_hex(8080);
    serial_puts(" CLIENT=");
    serial_write_hex((uint64_t)net_tcp_state(client));
    serial_puts(" SERVER=");
    serial_write_hex((uint64_t)net_tcp_state(server));
    serial_puts(" TX=");
    serial_write_hex(net_get_stats()->tcp_tx);
    serial_puts(" RX=");
    serial_write_hex(net_get_stats()->tcp_rx);
    serial_puts("\n");

    net_tcp_socket_free(client);
    net_tcp_socket_free(server);
    net_tcp_socket_free(listener);

    return 0;
}

int net_selftest(void)
{
    const struct net_stats *stats;

    if (net_init() != 0) {
        return net_selftest_fail("init");
    }

    if (net_link_up() == 0) {
        serial_puts("RBOS_L5_NET_ABSENT\n");
        serial_flush();
        return 0;
    }

    if (net_test_arp() != 0) {
        return -1;
    }
    if (net_test_wan_ipv4() != 0) {
        return -1;
    }
    if (net_test_udp() != 0) {
        return -1;
    }
    if (net_test_tcp() != 0) {
        return -1;
    }

    stats = net_get_stats();
    serial_puts("RBOS_L5_NET_SELFTEST_OK ARP=");
    serial_write_hex(stats->arp_rx);
    serial_puts(" IP=");
    serial_write_hex(stats->ip_rx);
    serial_puts(" UDP=");
    serial_write_hex(stats->udp_rx);
    serial_puts(" TCP=");
    serial_write_hex(stats->tcp_rx);
    serial_puts(" LOOPBACK=");
    serial_write_hex(stats->loopback_rx);
    serial_puts("\n");
    serial_flush();

    return 0;
}
