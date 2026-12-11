test "fd-table-dup: new tables bound their slot arrays and expose stable limits"
    import SimFdTable
    expect MAX_FDS to be 256
    expect FD_NONE to be -1
    expect F_DUPFD to be 0
    expect F_DUPFD_CLOEXEC to be 1030
    expect O_CLOEXEC to be 524288
    set t to SimFdTable.table_new(4)
    expect t.kind to be "fd_table"
    expect t.limit to be 4
    expect length(t.slots) to be 4
    expect length(t.ofds) to be 0
    expect t.slots[0] to be nothing
    expect t.open_count to be 0
    expect SimFdTable.table_open_count(t) to be 0
    set d to SimFdTable.table_new(0)
    expect d.limit to be MAX_FDS
    expect length(d.slots) to be MAX_FDS
    set neg to SimFdTable.table_new(-7)
    expect neg.limit to be MAX_FDS
end

test "fd-table-dup: open allocates the lowest free descriptor and validates access flags"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/etc/a", O_RDWR)
    expect a.ok to be yes
    expect a.fd to be 0
    expect a.entry.path to be "/etc/a"
    expect a.entry.kind to be "file"
    expect a.entry.readable to be yes
    expect a.entry.writable to be yes
    expect a.entry.offset to be 0
    expect a.entry.refs to be 1
    set t to a.table
    set b to SimFdTable.table_open(t, "/etc/b", O_RDONLY)
    expect b.ok to be yes
    expect b.fd to be 1
    expect b.entry.readable to be yes
    expect b.entry.writable to be no
    set t to b.table
    set c to SimFdTable.table_open(t, "/etc/c", O_WRONLY)
    expect c.fd to be 2
    expect c.entry.readable to be no
    expect c.entry.writable to be yes
    set t to c.table
    expect SimFdTable.table_open_count(t) to be 3
    expect SimFdTable.table_ofd_count(t) to be 3
    set bad to SimFdTable.table_open(t, "/etc/bad", 3)
    expect bad.ok to be no
    expect bad.reason to be "bad_flags"
    expect bad.errno to be EINVAL
    expect SimFdTable.table_open_count(bad.table) to be 3
    set neg to SimFdTable.table_open(t, "/etc/bad", 0 - 1)
    expect neg.ok to be no
    expect neg.errno to be EINVAL
end

test "fd-table-dup: open honours O_CLOEXEC and append position"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set clo to SimFdTable.table_open(t, "/etc/clo", O_RDONLY + O_CLOEXEC)
    expect clo.ok to be yes
    expect clo.entry.flags to be O_RDONLY + O_CLOEXEC
    expect clo.table.slots[clo.fd].cloexec to be yes
    set t to clo.table
    set app to SimFdTable.table_open(t, "/var/log", O_WRONLY + O_APPEND)
    expect app.ok to be yes
    expect app.entry.append to be yes
    set t to app.table
    set w1 to SimFdTable.table_write(t, app.fd, 7)
    expect w1.ok to be yes
    expect w1.offset to be 7
    set t to w1.table
    set w2 to SimFdTable.table_write(t, app.fd, 3)
    expect w2.offset to be 10
    expect w2.table.ofds[app.ofd_id].size to be 10
    expect w2.table.write_bytes to be 10
    set plain to SimFdTable.table_open(w2.table, "/tmp/plain", O_WRONLY)
    expect plain.table.slots[plain.fd].cloexec to be no
end

test "fd-table-dup: dup shares one open file description and preserves independent descriptor flags"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set o to SimFdTable.table_open_sized(t, "/etc/a", O_RDWR, 20)
    set t to o.table
    set d to SimFdTable.table_dup(t, o.fd)
    expect d.ok to be yes
    expect d.fd to be 1
    expect d.oldfd to be 0
    expect d.ofd_id to be o.ofd_id
    expect d.refs to be 2
    set t to d.table
    expect SimFdTable.table_open_count(t) to be 2
    expect SimFdTable.table_ofd_count(t) to be 1
    expect SimFdTable.table_refs(t, 0) to be 2
    expect SimFdTable.table_refs(t, 1) to be 2
    set c1 to SimFdTable.table_close(t, 0)
    expect c1.ok to be yes
    expect c1.refs to be 1
    set t to c1.table
    expect t.slots[0] to be nothing
    expect SimFdTable.table_open_count(t) to be 1
    expect SimFdTable.table_refs(t, 1) to be 1
    set still to SimFdTable.table_get(t, 1)
    expect still.ok to be yes
    expect still.entry.path to be "/etc/a"
    set gone to SimFdTable.table_get(t, 0)
    expect gone.ok to be no
    expect gone.reason to be "bad_fd"
    set c2 to SimFdTable.table_close(t, 1)
    expect c2.ok to be yes
    expect c2.refs to be 0
    set t to c2.table
    expect SimFdTable.table_open_count(t) to be 0
    expect SimFdTable.table_ofd_count(t) to be 0
    expect SimFdTable.table_refs(t, 1) to be 0
end

test "fd-table-dup: duplicated descriptors share the open file offset"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set o to SimFdTable.table_open_sized(t, "/etc/data", O_RDWR, 10)
    set t to o.table
    set d to SimFdTable.table_dup(t, 0)
    set t to d.table
    set r1 to SimFdTable.table_read(t, 0, 3)
    expect r1.ok to be yes
    expect r1.read to be 3
    expect r1.offset to be 3
    set t to r1.table
    set r2 to SimFdTable.table_read(t, 1, 4)
    expect r2.read to be 4
    expect r2.offset to be 7
    set t to r2.table
    expect SimFdTable.table_offset(t, 0) to be 7
    expect SimFdTable.table_offset(t, 1) to be 7
    set s to SimFdTable.table_lseek(t, 0, 0, SEEK_SET)
    expect s.ok to be yes
    expect s.offset to be 0
    set t to s.table
    set r3 to SimFdTable.table_read(t, 1, 2)
    expect r3.offset to be 2
    expect SimFdTable.table_offset(r3.table, 0) to be 2
    expect r3.table.ofds[o.ofd_id].reads to be 3
    expect r3.table.ofds[o.ofd_id].seeks to be 1
end

test "fd-table-dup: distinct opens keep independent offsets"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open_sized(t, "/etc/a", O_RDWR, 10)
    set t to a.table
    set b to SimFdTable.table_open_sized(t, "/etc/a", O_RDWR, 10)
    set t to b.table
    expect a.fd is not b.fd to be yes
    expect a.ofd_id is not b.ofd_id to be yes
    set ra to SimFdTable.table_read(t, a.fd, 4)
    set t to ra.table
    expect ra.offset to be 4
    expect SimFdTable.table_offset(t, b.fd) to be 0
    set rb to SimFdTable.table_read(t, b.fd, 2)
    expect rb.offset to be 2
    expect SimFdTable.table_offset(rb.table, a.fd) to be 4
end

test "fd-table-dup: F_DUPFD allocates at or above the requested minimum"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDONLY)
    set t to a.table
    set b to SimFdTable.table_open(t, "/b", O_RDONLY)
    set t to b.table
    set c to SimFdTable.table_open(t, "/c", O_RDONLY)
    set t to c.table
    set hi to SimFdTable.table_dup_min(t, 0, 5)
    expect hi.ok to be yes
    expect hi.fd to be 5
    set t to hi.table
    set low to SimFdTable.table_dup_min(t, 0, 2)
    expect low.ok to be yes
    expect low.fd to be 3
    set t to low.table
    set c3 to SimFdTable.table_close(t, 3)
    set t to c3.table
    set reuse to SimFdTable.table_dup_min(t, 0, 3)
    expect reuse.fd to be 3
    set bad_old to SimFdTable.table_dup_min(reuse.table, 99, 0)
    expect bad_old.ok to be no
    expect bad_old.errno to be EBADF
    set bad_min to SimFdTable.table_dup_min(reuse.table, 0, 0 - 1)
    expect bad_min.ok to be no
    expect bad_min.errno to be EINVAL
    set out to SimFdTable.table_dup_min(reuse.table, 0, 8)
    expect out.ok to be no
    expect out.errno to be EINVAL
    expect out.reason to be "bad_min_fd"
    set huge_min to SimFdTable.table_dup_min(reuse.table, 0, 9999)
    expect huge_min.ok to be no
    expect huge_min.errno to be EINVAL
end

test "fd-table-dup: descriptor exhaustion reports EMFILE without mutating the table"
    import SimFdTable
    set t to SimFdTable.table_new(3)
    set a to SimFdTable.table_open(t, "/a", O_RDONLY)
    set b to SimFdTable.table_open(a.table, "/b", O_RDONLY)
    set c to SimFdTable.table_open(b.table, "/c", O_RDONLY)
    expect c.fd to be 2
    set t to c.table
    set full to SimFdTable.table_open(t, "/d", O_RDONLY)
    expect full.ok to be no
    expect full.errno to be EMFILE
    expect full.reason to be "emfile"
    expect SimFdTable.table_open_count(full.table) to be 3
    expect length(full.table.ofds) to be 3
    set dup_full to SimFdTable.table_dup(t, 0)
    expect dup_full.ok to be no
    expect dup_full.errno to be EMFILE
    expect SimFdTable.table_refs(t, 0) to be 1
    set closed to SimFdTable.table_close(t, 1)
    set t to closed.table
    set reuse to SimFdTable.table_dup(t, 0)
    expect reuse.ok to be yes
    expect reuse.fd to be 1
    expect reuse.table.dup_count to be 1
end

test "fd-table-dup: dup2 replaces a target descriptor and closes it exactly once"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open_sized(t, "/a", O_RDWR, 5)
    set t to a.table
    set b to SimFdTable.table_open_sized(t, "/b", O_RDWR, 9)
    set t to b.table
    expect SimFdTable.table_ofd_count(t) to be 2
    set d to SimFdTable.table_dup2(t, 0, 1)
    expect d.ok to be yes
    expect d.fd to be 1
    expect d.replaced to be yes
    expect d.ofd_id to be a.ofd_id
    expect d.refs to be 2
    set t to d.table
    expect SimFdTable.table_open_count(t) to be 2
    expect SimFdTable.table_ofd_count(t) to be 1
    expect SimFdTable.table_get(t, 1).entry.path to be "/a"
    expect SimFdTable.table_get(t, 1).entry.refs to be 2
    set w to SimFdTable.table_write(t, 1, 4)
    expect w.offset to be 4
    set t to w.table
    expect SimFdTable.table_offset(t, 0) to be 4
    expect SimFdTable.table_refs(t, 0) to be 2
    set c to SimFdTable.table_close(t, 0)
    set t to c.table
    expect SimFdTable.table_refs(t, 1) to be 1
    expect SimFdTable.table_get(t, 1).entry.open to be yes
    set same to SimFdTable.table_dup2(t, 1, 1)
    expect same.ok to be yes
    expect same.reason to be "same_fd"
    expect same.replaced to be no
    expect same.refs to be 1
    set t to same.table
    set bad_old to SimFdTable.table_dup2(t, 77, 1)
    expect bad_old.ok to be no
    expect bad_old.errno to be EBADF
    expect SimFdTable.table_refs(bad_old.table, 1) to be 1
    set bad_new to SimFdTable.table_dup2(t, 1, 77)
    expect bad_new.ok to be no
    expect bad_new.errno to be EBADF
    expect SimFdTable.table_refs(bad_new.table, 1) to be 1
end

test "fd-table-dup: dup2 over another descriptor of the same open file description balances references"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to a.table
    set d to SimFdTable.table_dup(t, 0)
    set t to d.table
    expect SimFdTable.table_refs(t, 0) to be 2
    set r to SimFdTable.table_dup2(t, 0, 1)
    expect r.ok to be yes
    expect r.replaced to be yes
    expect r.refs to be 2
    set t to r.table
    expect SimFdTable.table_refs(t, 0) to be 2
    expect SimFdTable.table_ofd_count(t) to be 1
    set c1 to SimFdTable.table_close(t, 0)
    set t to c1.table
    set c2 to SimFdTable.table_close(t, 1)
    expect c2.refs to be 0
    expect SimFdTable.table_ofd_count(c2.table) to be 0
end

test "fd-table-dup: dup3 enforces distinct descriptors and supports O_CLOEXEC"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to a.table
    set d to SimFdTable.table_dup3(t, 0, 3, 0)
    expect d.ok to be yes
    expect d.fd to be 3
    expect d.refs to be 2
    expect d.table.slots[3].cloexec to be no
    set t to d.table
    set e to SimFdTable.table_dup3(t, 0, 4, O_CLOEXEC)
    expect e.ok to be yes
    expect e.fd to be 4
    expect e.refs to be 3
    expect e.table.slots[4].cloexec to be yes
    set t to e.table
    expect t.dup3_count to be 2
    set same to SimFdTable.table_dup3(t, 3, 3, 0)
    expect same.ok to be no
    expect same.errno to be EINVAL
    expect same.reason to be "same_fd"
    set bad_flags to SimFdTable.table_dup3(t, 0, 5, 1)
    expect bad_flags.ok to be no
    expect bad_flags.errno to be EINVAL
    expect bad_flags.reason to be "bad_flags"
    set bad_old to SimFdTable.table_dup3(t, 99, 5, 0)
    expect bad_old.ok to be no
    expect bad_old.errno to be EBADF
    set bad_new to SimFdTable.table_dup3(t, 0, 99, 0)
    expect bad_new.ok to be no
    expect bad_new.errno to be EBADF
    expect SimFdTable.table_refs(bad_new.table, 0) to be 3
end

test "fd-table-dup: descriptor close-on-exec flags are per descriptor and survive only where set"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDWR + O_CLOEXEC)
    set t to a.table
    expect SimFdTable.table_get_cloexec(t, 0).cloexec to be yes
    set d to SimFdTable.table_dup(t, 0)
    set t to d.table
    expect SimFdTable.table_get_cloexec(t, 1).cloexec to be no
    set s1 to SimFdTable.table_set_cloexec(t, 1, yes)
    expect s1.cloexec to be yes
    set t to s1.table
    expect SimFdTable.table_get_cloexec(t, 0).cloexec to be yes
    set s2 to SimFdTable.table_set_cloexec(t, 0, no)
    expect s2.cloexec to be no
    set t to s2.table
    expect SimFdTable.table_get_cloexec(t, 0).cloexec to be no
    expect SimFdTable.table_get_cloexec(t, 1).cloexec to be yes
    set d2 to SimFdTable.table_dup2(t, 1, 2)
    expect d2.table.slots[2].cloexec to be no
    set d3 to SimFdTable.table_dup3(d2.table, 1, 3, O_CLOEXEC)
    expect d3.table.slots[3].cloexec to be yes
    set bad to SimFdTable.table_set_cloexec(d3.table, 99, yes)
    expect bad.ok to be no
    expect bad.errno to be EBADF
    set bad_get to SimFdTable.table_get_cloexec(d3.table, 99)
    expect bad_get.ok to be no
    expect bad_get.errno to be EBADF
end

test "fd-table-dup: closing every duplicated descriptor releases the shared open file description"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to a.table
    set d1 to SimFdTable.table_dup(t, 0)
    set t to d1.table
    set d2 to SimFdTable.table_dup(t, 0)
    set t to d2.table
    expect SimFdTable.table_refs(t, 0) to be 3
    expect SimFdTable.table_ofd_count(t) to be 1
    set c1 to SimFdTable.table_close(t, 2)
    expect c1.refs to be 2
    expect SimFdTable.table_ofd_count(c1.table) to be 1
    set c2 to SimFdTable.table_close(c1.table, 1)
    expect c2.refs to be 1
    expect SimFdTable.table_ofd_count(c2.table) to be 1
    set c3 to SimFdTable.table_close(c2.table, 0)
    expect c3.refs to be 0
    expect SimFdTable.table_ofd_count(c3.table) to be 0
    expect c3.table.close_count to be 3
    set again to SimFdTable.table_close(c3.table, 0)
    expect again.ok to be no
    expect again.errno to be EBADF
end

test "fd-table-dup: access modes are enforced through duplicated descriptors"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set ro to SimFdTable.table_open(t, "/a", O_RDONLY)
    set t to ro.table
    set dro to SimFdTable.table_dup(t, ro.fd)
    set t to dro.table
    set wr_bad to SimFdTable.table_write(t, dro.fd, 4)
    expect wr_bad.ok to be no
    expect wr_bad.errno to be EBADF
    expect wr_bad.reason to be "not_writable"
    set wo to SimFdTable.table_open(wr_bad.table, "/b", O_WRONLY)
    set t to wo.table
    set rd_bad to SimFdTable.table_read(t, wo.fd, 4)
    expect rd_bad.ok to be no
    expect rd_bad.errno to be EBADF
    expect rd_bad.reason to be "not_readable"
    set rw to SimFdTable.table_open(rd_bad.table, "/c", O_RDWR)
    set t to rw.table
    set wr to SimFdTable.table_write(t, rw.fd, 4)
    expect wr.ok to be yes
    set rd to SimFdTable.table_read(wr.table, rw.fd, 4)
    expect rd.ok to be yes
    expect rd.read to be 0
end

test "fd-table-dup: lseek applies shared-offset semantics and validates arguments"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open_sized(t, "/a", O_RDWR, 10)
    set t to a.table
    set d to SimFdTable.table_dup(t, 0)
    set t to d.table
    set endpos to SimFdTable.table_lseek(t, 1, 0 - 2, SEEK_END)
    expect endpos.ok to be yes
    expect endpos.offset to be 8
    set t to endpos.table
    set cur to SimFdTable.table_lseek(t, 0, 1, SEEK_CUR)
    expect cur.offset to be 9
    set t to cur.table
    set set0 to SimFdTable.table_lseek(t, 1, 0, SEEK_SET)
    expect set0.offset to be 0
    set t to set0.table
    expect SimFdTable.table_offset(t, 0) to be 0
    set neg to SimFdTable.table_lseek(t, 0, 0 - 1, SEEK_SET)
    expect neg.ok to be no
    expect neg.errno to be EINVAL
    expect SimFdTable.table_offset(neg.table, 1) to be 0
    set bad_whence to SimFdTable.table_lseek(t, 0, 0, 9)
    expect bad_whence.ok to be no
    expect bad_whence.errno to be EINVAL
    set bad_fd to SimFdTable.table_lseek(t, 99, 0, SEEK_SET)
    expect bad_fd.ok to be no
    expect bad_fd.errno to be EBADF
    set direct to SimFdTable.table_set_offset(t, 1, 6)
    expect direct.offset to be 6
    expect SimFdTable.table_offset(direct.table, 0) to be 6
    set bad_direct to SimFdTable.table_set_offset(direct.table, 1, 0 - 1)
    expect bad_direct.ok to be no
    expect bad_direct.errno to be EINVAL
end

test "fd-table-dup: writes through one descriptor extend the size seen by the duplicate"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to a.table
    set d to SimFdTable.table_dup(t, 0)
    set t to d.table
    set w to SimFdTable.table_write(t, 0, 6)
    expect w.offset to be 6
    set t to w.table
    expect SimFdTable.table_offset(t, 1) to be 6
    set r to SimFdTable.table_read(t, 1, 4)
    expect r.read to be 0
    expect r.offset to be 6
    set t to r.table
    set s to SimFdTable.table_lseek(t, 1, 0, SEEK_SET)
    set t to s.table
    set r2 to SimFdTable.table_read(t, 1, 4)
    expect r2.read to be 4
    expect r2.offset to be 4
    expect SimFdTable.table_offset(r2.table, 0) to be 4
end

test "fd-table-dup: open, close, dup, dup2, and dup3 bookkeeping is auditable"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to a.table
    set d to SimFdTable.table_dup(t, 0)
    set t to d.table
    set r2 to SimFdTable.table_dup2(t, 0, 2)
    set t to r2.table
    set r3 to SimFdTable.table_dup3(t, 0, 3, O_CLOEXEC)
    set t to r3.table
    expect t.dup_count to be 1
    expect t.dup2_count to be 1
    expect t.dup3_count to be 1
    set c to SimFdTable.table_close(t, 1)
    set t to c.table
    expect t.close_count to be 1
    expect t.open_count to be 3
    expect SimFdTable.table_ofd_count(t) to be 1
    expect SimFdTable.table_refs(t, 3) to be 3
end

test "fd-table-dup: compatibility aliases expose the same descriptor semantics"
    import SimFdTable
    expect SimFdTable.fdtable_new(5).limit to be 5
    expect SimFdTable.fdt_new(6).limit to be 6
    expect SimFdTable.new_fd_table(7).limit to be 7
    set t to SimFdTable.new_fd_table(8)
    set a to SimFdTable.fd_open(t, "/alias/a", O_RDWR)
    expect a.ok to be yes
    expect a.entry.path to be "/alias/a"
    set t to a.table
    set b to SimFdTable.fd_alloc(t, "/alias/b", O_RDONLY)
    expect b.fd to be 1
    set t to b.table
    set d to SimFdTable.fd_dup(t, a.fd)
    expect d.fd to be 2
    set t to d.table
    set g to SimFdTable.fd_get(t, 2)
    expect g.ok to be yes
    expect g.entry.path to be "/alias/a"
    expect g.record.cloexec to be no
    set s to SimFdTable.fd_set_cloexec(t, 2, yes)
    expect SimFdTable.fd_get_cloexec(s.table, 2).cloexec to be yes
    set t to s.table
    set d2 to SimFdTable.fd_dup2(t, a.fd, 4)
    expect d2.fd to be 4
    set t to d2.table
    set d3 to SimFdTable.fd_dup3(t, a.fd, 5, O_CLOEXEC)
    expect d3.fd to be 5
    expect d3.table.slots[5].cloexec to be yes
    set t to d3.table
    set off to SimFdTable.fd_set_offset(t, 5, 3)
    expect SimFdTable.fd_lseek(off.table, 4, 1, SEEK_CUR).offset to be 4
    set t to off.table
    set w to SimFdTable.fd_write(t, 5, 2)
    expect w.ok to be yes
    set rd to SimFdTable.fd_read(w.table, 5, 1)
    expect rd.ok to be yes
    set cl to SimFdTable.fd_close(rd.table, 2)
    expect cl.ok to be yes
    set dupmin to SimFdTable.fd_dup_min(cl.table, a.fd, 6)
    expect dupmin.fd to be 6
end

test "fd-table-dup: failures leave the reference count and open-descriptor accounting intact"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to a.table
    set d to SimFdTable.table_dup(t, 0)
    set t to d.table
    set before_refs to SimFdTable.table_refs(t, 0)
    set before_open to SimFdTable.table_open_count(t)
    set bad1 to SimFdTable.table_dup(t, 99)
    expect bad1.ok to be no
    expect SimFdTable.table_refs(bad1.table, 0) to be before_refs
    expect SimFdTable.table_open_count(bad1.table) to be before_open
    set bad2 to SimFdTable.table_dup_min(t, 99, 0)
    expect bad2.ok to be no
    expect SimFdTable.table_refs(bad2.table, 0) to be before_refs
    set bad3 to SimFdTable.table_dup2(t, 99, 0)
    expect bad3.ok to be no
    expect SimFdTable.table_open_count(bad3.table) to be before_open
    set bad4 to SimFdTable.table_dup2(t, 0, 99)
    expect bad4.ok to be no
    expect SimFdTable.table_open_count(bad4.table) to be before_open
    set bad5 to SimFdTable.table_dup3(t, 0, 0, 0)
    expect bad5.ok to be no
    expect SimFdTable.table_open_count(bad5.table) to be before_open
    expect SimFdTable.table_refs(bad5.table, 0) to be before_refs
    set bad6 to SimFdTable.table_close(t, 99)
    expect bad6.ok to be no
    expect SimFdTable.table_open_count(bad6.table) to be before_open
end

test "fd-table-dup: explicit open file descriptions can be installed and duped directly"
    import SimFdTable
    set t to SimFdTable.table_new(4)
    set added to SimFdTable.table_add_ofd(t, "pipe", "/dev/pipe", O_RDWR, 0)
    expect added.ok to be yes
    expect added.ofd_id to be 0
    set t to added.table
    set ins to SimFdTable.table_install(t, 2, added.ofd_id, yes)
    expect ins.ok to be yes
    expect ins.table.slots[2].cloexec to be yes
    set t to ins.table
    expect SimFdTable.table_get(t, 2).entry.kind to be "pipe"
    set d to SimFdTable.table_dup(t, 2)
    expect d.fd to be 0
    expect d.refs to be 2
    set t to d.table
    set bad_install to SimFdTable.table_install(t, 9, 0, no)
    expect bad_install.ok to be no
    expect bad_install.reason to be "bad_fd"
    set bad_add to SimFdTable.table_add_ofd(t, "pipe", "/dev/bad", 3, 0)
    expect bad_add.ok to be no
    expect bad_add.reason to be "bad_flags"
end

test "fd-table-dup: install rejects invalid and closed open file descriptions"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set added to SimFdTable.table_add_ofd(t, "file", "/a", O_RDWR, 0)
    set t to added.table
    set neg to SimFdTable.table_install(t, 1, 0 - 1, no)
    expect neg.ok to be no
    expect neg.reason to be "bad_ofd"
    expect neg.errno to be EBADF
    expect SimFdTable.table_open_count(neg.table) to be 0
    set high to SimFdTable.table_install(t, 1, 99, no)
    expect high.ok to be no
    expect high.reason to be "bad_ofd"
    expect high.errno to be EBADF
    expect length(high.table.ofds) to be 1
    set ok1 to SimFdTable.table_install(t, 0, added.ofd_id, no)
    expect ok1.ok to be yes
    set closed_table to SimFdTable.table_close(ok1.table, 0)
    expect closed_table.ok to be yes
    set closed to SimFdTable.table_install(closed_table.table, 1, added.ofd_id, no)
    expect closed.ok to be no
    expect closed.reason to be "closed"
    expect closed.errno to be EBADF
    expect SimFdTable.table_open_count(closed.table) to be 0
    expect closed.table.slots[1] to be nothing
end

test "fd-table-dup: install over an occupied slot releases the old description without accounting drift"
    import SimFdTable
    set t to SimFdTable.table_new(8)
    set a to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to a.table
    set b to SimFdTable.table_add_ofd(t, "file", "/b", O_RDWR, 0)
    set t to b.table
    set ins to SimFdTable.table_install(t, 0, b.ofd_id, yes)
    expect ins.ok to be yes
    set t to ins.table
    expect SimFdTable.table_open_count(t) to be 1
    expect SimFdTable.table_ofd_count(t) to be 1
    expect SimFdTable.table_refs(t, 0) to be 1
    expect SimFdTable.table_get(t, 0).entry.path to be "/b"
    expect t.slots[0].cloexec to be yes
    set old to SimFdTable.ofd_get(t, a.ofd_id)
    expect old.ok to be no
    expect old.reason to be "closed"
    set again to SimFdTable.table_install(t, 0, b.ofd_id, no)
    expect again.ok to be yes
    expect again.table.slots[0].cloexec to be no
    expect SimFdTable.table_refs(again.table, 0) to be 1
    expect SimFdTable.table_open_count(again.table) to be 1
    set c to SimFdTable.table_close(again.table, 0)
    expect c.refs to be 0
    expect SimFdTable.table_open_count(c.table) to be 0
    expect SimFdTable.table_ofd_count(c.table) to be 0
end

test "fd-table-dup: closed open file descriptions are recycled and growth stays bounded"
    import SimFdTable
    set t to SimFdTable.table_new(4)
    set i to 0
    while i < 32
        set o to SimFdTable.table_open(t, "/cycle", O_RDWR)
        expect o.ok to be yes
        expect o.ofd_id to be 0
        set t to o.table
        set n to length(t.ofds)
        expect n <= 4 to be yes
        expect SimFdTable.table_open_count(t) to be 1
        set c to SimFdTable.table_close(t, o.fd)
        expect c.ok to be yes
        set t to c.table
        expect SimFdTable.table_open_count(t) to be 0
        expect SimFdTable.table_ofd_count(t) to be 0
        set i to i + 1
    end
    set n2 to length(t.ofds)
    expect n2 to be 1
end

test "fd-table-dup: open file description creation is bounded by the table limit"
    import SimFdTable
    set t to SimFdTable.table_new(2)
    set a to SimFdTable.table_add_ofd(t, "file", "/a", O_RDWR, 0)
    expect a.ok to be yes
    set t to a.table
    set b to SimFdTable.table_add_ofd(t, "file", "/b", O_RDWR, 0)
    expect b.ok to be yes
    set t to b.table
    set over to SimFdTable.table_add_ofd(t, "file", "/c", O_RDWR, 0)
    expect over.ok to be no
    expect over.reason to be "emfile"
    expect over.errno to be EMFILE
    expect length(over.table.ofds) to be 2
    set ia to SimFdTable.table_install(t, 0, a.ofd_id, no)
    expect ia.ok to be yes
    set c to SimFdTable.table_close(ia.table, 0)
    expect c.ok to be yes
    set reused to SimFdTable.table_add_ofd(c.table, "file", "/reuse", O_RDWR, 0)
    expect reused.ok to be yes
    expect reused.ofd_id to be a.ofd_id
    expect length(reused.table.ofds) to be 2
end

test "fd-table-dup: sizes and I/O lengths are validated before mutation"
    import SimFdTable
    expect MAX_BYTES > 0 to be yes
    set t to SimFdTable.table_new(4)
    set neg_size to SimFdTable.table_open_sized(t, "/a", O_RDWR, 0 - 1)
    expect neg_size.ok to be no
    expect neg_size.reason to be "bad_size"
    expect neg_size.errno to be EINVAL
    expect SimFdTable.table_open_count(neg_size.table) to be 0
    expect length(neg_size.table.ofds) to be 0
    set big_size to SimFdTable.table_open_sized(t, "/a", O_RDWR, MAX_BYTES + 1)
    expect big_size.ok to be no
    expect big_size.reason to be "bad_size"
    expect big_size.errno to be EINVAL
    expect SimFdTable.table_open_count(big_size.table) to be 0
    set neg_add to SimFdTable.table_add_ofd(t, "file", "/a", O_RDWR, 0 - 5)
    expect neg_add.ok to be no
    expect neg_add.reason to be "bad_size"
    expect neg_add.errno to be EINVAL
    set big_add to SimFdTable.table_add_ofd(t, "file", "/a", O_RDWR, MAX_BYTES + 1)
    expect big_add.ok to be no
    expect big_add.reason to be "bad_size"
    expect big_add.errno to be EINVAL
    set o to SimFdTable.table_open_sized(t, "/a", O_RDWR, 4)
    set t to o.table
    set big_read to SimFdTable.table_read(t, 0, MAX_BYTES + 1)
    expect big_read.ok to be no
    expect big_read.reason to be "bad_length"
    expect big_read.errno to be EINVAL
    expect SimFdTable.table_offset(big_read.table, 0) to be 0
    set big_write to SimFdTable.table_write(t, 0, MAX_BYTES + 1)
    expect big_write.ok to be no
    expect big_write.reason to be "bad_length"
    expect big_write.errno to be EINVAL
    expect SimFdTable.table_offset(big_write.table, 0) to be 0
    set setmax to SimFdTable.table_set_offset(t, 0, MAX_BYTES)
    expect setmax.ok to be yes
    set over_write to SimFdTable.table_write(setmax.table, 0, 2)
    expect over_write.ok to be no
    expect over_write.reason to be "bad_length"
    expect over_write.errno to be EINVAL
    expect SimFdTable.table_offset(over_write.table, 0) to be MAX_BYTES
    expect SimFdTable.table_open_count(over_write.table) to be 1
end

test "fd-table-dup: install same ofd is idempotent and does not leak refs or drift counts"
    import SimFdTable
    set t to SimFdTable.table_new(4)
    set a to SimFdTable.table_add_ofd(t, "file", "/a", O_RDWR, 0)
    set t to a.table
    set ins to SimFdTable.table_install(t, 1, a.ofd_id, no)
    expect ins.ok to be yes
    set t to ins.table
    expect SimFdTable.table_refs(t, 1) to be 1
    expect SimFdTable.table_open_count(t) to be 1
    set again to SimFdTable.table_install(t, 1, a.ofd_id, yes)
    expect again.ok to be yes
    set t to again.table
    expect SimFdTable.table_refs(t, 1) to be 1
    expect SimFdTable.table_open_count(t) to be 1
    expect t.slots[1].cloexec to be yes
    set off to SimFdTable.table_install(t, 1, a.ofd_id, no)
    expect off.ok to be yes
    expect off.table.slots[1].cloexec to be no
    expect SimFdTable.table_refs(off.table, 1) to be 1
    expect SimFdTable.table_open_count(off.table) to be 1
end

test "fd-table-dup: lseek and set_offset reject offsets beyond MAX_BYTES"
    import SimFdTable
    set t to SimFdTable.table_new(4)
    set o to SimFdTable.table_open_sized(t, "/a", O_RDWR, 10)
    set t to o.table
    set bad_set to SimFdTable.table_set_offset(t, 0, MAX_BYTES + 1)
    expect bad_set.ok to be no
    expect bad_set.reason to be "bad_offset"
    expect bad_set.errno to be EINVAL
    expect SimFdTable.table_offset(bad_set.table, 0) to be 0
    set bad_seek to SimFdTable.table_lseek(t, 0, MAX_BYTES + 1, SEEK_SET)
    expect bad_seek.ok to be no
    expect bad_seek.reason to be "bad_offset"
    expect bad_seek.errno to be EINVAL
    expect SimFdTable.table_offset(bad_seek.table, 0) to be 0
    set ok_seek to SimFdTable.table_lseek(t, 0, MAX_BYTES, SEEK_SET)
    expect ok_seek.ok to be yes
    expect ok_seek.offset to be MAX_BYTES
end

test "fd-table-dup: write rejects count that would overflow offset bounds"
    import SimFdTable
    set t to SimFdTable.table_new(4)
    set o to SimFdTable.table_open_sized(t, "/a", O_RDWR, 0)
    set t to o.table
    set at_max to SimFdTable.table_set_offset(t, 0, MAX_BYTES - 2)
    expect at_max.ok to be yes
    set t to at_max.table
    set over to SimFdTable.table_write(t, 0, 4)
    expect over.ok to be no
    expect over.reason to be "bad_length"
    expect over.errno to be EINVAL
    expect SimFdTable.table_offset(over.table, 0) to be MAX_BYTES - 2
    expect SimFdTable.table_open_count(over.table) to be 1
end

test "fd-table-dup: dup2 and dup3 propagate bad target fd without mutating source"
    import SimFdTable
    set t to SimFdTable.table_new(4)
    set o to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to o.table
    set d2 to SimFdTable.table_dup2(t, 0, 99)
    expect d2.ok to be no
    expect d2.reason to be "bad_fd"
    expect d2.errno to be EBADF
    expect SimFdTable.table_refs(d2.table, 0) to be 1
    expect SimFdTable.table_open_count(d2.table) to be 1
    set d3 to SimFdTable.table_dup3(t, 0, 99, 0)
    expect d3.ok to be no
    expect d3.reason to be "bad_fd"
    expect d3.errno to be EBADF
    expect SimFdTable.table_refs(d3.table, 0) to be 1
    expect SimFdTable.table_open_count(d3.table) to be 1
end

test "fd-table-dup: open refuses when ofd storage is exhausted but slot space exists"
    import SimFdTable
    set t to SimFdTable.table_new(2)
    set a to SimFdTable.table_open(t, "/a", O_RDWR)
    set t to a.table
    set b to SimFdTable.table_open(t, "/b", O_RDWR)
    set t to b.table
    set c to SimFdTable.table_close(t, 0)
    set t to c.table
    set d to SimFdTable.table_close(t, 1)
    set t to d.table
    expect SimFdTable.table_open_count(t) to be 0
    expect length(t.ofds) to be 2
    set r1 to SimFdTable.table_open(t, "/r1", O_RDWR)
    expect r1.ok to be yes
    set t to r1.table
    set r2 to SimFdTable.table_open(t, "/r2", O_RDWR)
    expect r2.ok to be yes
    set t to r2.table
    set r3 to SimFdTable.table_open(t, "/r3", O_RDWR)
    expect r3.ok to be no
    expect r3.errno to be EMFILE
    expect SimFdTable.table_open_count(r3.table) to be 2
end
