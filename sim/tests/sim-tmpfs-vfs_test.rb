test "tmpfs-vfs: tmpfs_new creates an empty in-memory filesystem with usage accounting"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    expect fs.kind to be "tmpfs"
    expect fs.name to be "tmpfs"
    expect fs.bytes_used to be 0
    expect fs.bytes_peak to be 0
    expect fs.inodes_used to be 1
    expect fs.max_bytes to be 1048576
    expect fs.max_inodes to be 256
    expect length(fs.fds.slots) to be 16
    set usage to SimVfs.tmpfs_usage(fs)
    expect usage.ok to be yes
    expect usage.bytes_used to be 0
    expect usage.inodes_used to be 1
    set root to SimVfs.fs_lookup(fs, "/")
    expect root.ok to be yes
    expect root.inode.kind to be "dir"
end

test "tmpfs-vfs: tmpfs mounts through VFS and serves file and directory operations"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set m to SimVfs.tmpfs_mount(vfs, "/mnt/tmpfs")
    expect m.ok to be yes
    set vfs to m.fs
    expect SimVfs.fs_mounted(vfs, "/mnt/tmpfs") to be yes
    expect SimVfs.fs_mounted(vfs, "/mnt/tmpfs/etc/motd") to be yes
    expect SimVfs.fs_mounted(vfs, "/mnt") to be no
    set mk to SimVfs.vfs_mkdir_p(vfs, "/mnt/tmpfs/etc")
    expect mk.ok to be yes
    set vfs to mk.fs
    set wr to SimVfs.vfs_write_file(vfs, "/mnt/tmpfs/etc/motd", "hello tmpfs")
    expect wr.ok to be yes
    set vfs to wr.fs
    set rd to SimVfs.vfs_read_file(vfs, "/mnt/tmpfs/etc/motd")
    expect rd.ok to be yes
    expect rd.data to be "hello tmpfs"
    set ls to SimVfs.vfs_list(vfs, "/mnt/tmpfs/etc")
    expect ls.ok to be yes
    expect length(ls.entries) to be 1
    expect ls.entries[0] to be "motd"
    set st to SimVfs.vfs_stat(vfs, "/mnt/tmpfs/etc/motd")
    expect st.ok to be yes
    expect st.kind to be "file"
    expect st.size to be 11
    expect SimVfs.vfs_read_file(vfs, "/etc/motd").ok to be no
    set root_rd to SimVfs.vfs_read_file(vfs, "/motd")
    expect root_rd.ok to be no
end

test "tmpfs-vfs: tmpfs file descriptors support read write append and close through VFS"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/tmp").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/tmp/data.txt", "abcd").fs
    set op to SimVfs.vfs_open(vfs, "/mnt/tmp/data.txt", 2)
    expect op.ok to be yes
    set vfs to op.fs
    set rd1 to SimVfs.vfs_read_fd(vfs, op.fd, 2)
    expect rd1.ok to be yes
    expect rd1.data to be "ab"
    expect rd1.eof to be no
    set vfs to rd1.fs
    set wr to SimVfs.vfs_write_fd(vfs, op.fd, "XY")
    expect wr.ok to be yes
    set vfs to wr.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/tmp/data.txt").data to be "abXY"
    set cl to SimVfs.vfs_close(vfs, op.fd)
    expect cl.ok to be yes
    set vfs to cl.fs
    set app to SimVfs.vfs_open(vfs, "/mnt/tmp/data.txt", 3)
    expect app.ok to be yes
    set vfs to app.fs
    set a1 to SimVfs.vfs_write_fd(vfs, app.fd, "!")
    expect a1.ok to be yes
    set vfs to a1.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/tmp/data.txt").data to be "abXY!"
    set eof to SimVfs.vfs_read_fd(vfs, app.fd, 4)
    expect eof.ok to be yes
    expect eof.data to be ""
    expect eof.eof to be yes
end

test "tmpfs-vfs: tmpfs unlink frees bytes and inodes and preserves non-empty directories"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_mkdir_p(fs, "/dir").fs
    set fs to SimVfs.fs_write_file(fs, "/dir/a.txt", "12345", 420).fs
    set fs to SimVfs.fs_write_file(fs, "/dir/b.txt", "678", 420).fs
    expect fs.bytes_used to be 8
    expect fs.bytes_peak to be 8
    expect fs.inodes_used to be 4
    set non_empty to SimVfs.fs_unlink(fs, "/dir")
    expect non_empty.ok to be no
    expect non_empty.reason to be "not_empty"
    set rm_a to SimVfs.fs_unlink(fs, "/dir/a.txt")
    expect rm_a.ok to be yes
    set fs to rm_a.fs
    expect fs.bytes_used to be 3
    expect fs.bytes_peak to be 8
    expect fs.inodes_used to be 3
    expect SimVfs.fs_read_file(fs, "/dir/a.txt").ok to be no
    set rm_b to SimVfs.fs_unlink(fs, "/dir/b.txt")
    expect rm_b.ok to be yes
    set fs to rm_b.fs
    expect fs.bytes_used to be 0
    expect fs.inodes_used to be 2
    set rm_dir to SimVfs.fs_unlink(fs, "/dir")
    expect rm_dir.ok to be yes
    expect rm_dir.fs.inodes_used to be 1
end

test "tmpfs-vfs: tmpfs enforces byte capacity on create update and mount wrappers"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set m to SimVfs.tmpfs_mount_with(vfs, "/mnt/small", 6, 8)
    expect m.ok to be yes
    set vfs to m.fs
    set ok1 to SimVfs.vfs_write_file(vfs, "/mnt/small/a.txt", "1234")
    expect ok1.ok to be yes
    set vfs to ok1.fs
    set fail1 to SimVfs.vfs_write_file(vfs, "/mnt/small/b.txt", "5678")
    expect fail1.ok to be no
    expect fail1.reason to be "no_space"
    set vfs to fail1.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/small/b.txt").ok to be no
    set grow to SimVfs.vfs_write_file(vfs, "/mnt/small/a.txt", "123456")
    expect grow.ok to be yes
    set vfs to grow.fs
    set shrink to SimVfs.vfs_write_file(vfs, "/mnt/small/a.txt", "12")
    expect shrink.ok to be yes
    set vfs to shrink.fs
    set ok2 to SimVfs.vfs_write_file(vfs, "/mnt/small/b.txt", "3456")
    expect ok2.ok to be yes
    set vfs to ok2.fs
    set too_big to SimVfs.vfs_write_file(vfs, "/mnt/small/a.txt", "1234567")
    expect too_big.ok to be no
    expect too_big.reason to be "no_space"
    set mounted_fs to SimVfs.resolve_mount(vfs, "/mnt/small/a.txt").fs
    set usage to SimVfs.tmpfs_usage(mounted_fs)
    expect usage.bytes_used to be 6
    expect usage.bytes_peak to be 6
end

test "tmpfs-vfs: tmpfs enforces inode capacity and reclaims slots after unlink"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(64, 3)
    set mk to SimVfs.fs_mkdir(fs, "/one")
    expect mk.ok to be yes
    set fs to mk.fs
    set wr to SimVfs.fs_write_file(fs, "/one/file.txt", "x", 420)
    expect wr.ok to be yes
    set fs to wr.fs
    expect fs.inodes_used to be 3
    set full_file to SimVfs.fs_write_file(fs, "/full.txt", "y", 420)
    expect full_file.ok to be no
    expect full_file.reason to be "no_inodes"
    set full_dir to SimVfs.fs_mkdir(fs, "/two")
    expect full_dir.ok to be no
    expect full_dir.reason to be "no_inodes"
    set rm to SimVfs.fs_unlink(fs, "/one/file.txt")
    expect rm.ok to be yes
    set fs to rm.fs
    expect fs.inodes_used to be 2
    set reuse to SimVfs.fs_write_file(fs, "/reused.txt", "z", 420)
    expect reuse.ok to be yes
    set fs to reuse.fs
    expect fs.inodes_used to be 3
    expect SimVfs.fs_read_file(fs, "/reused.txt").data to be "z"
end

test "tmpfs-vfs: multiple tmpfs mounts stay isolated and mount replacement preserves selections"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/b").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/only-a.txt", "alpha").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/b/only-b.txt", "beta").fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/only-a.txt").data to be "alpha"
    expect SimVfs.vfs_read_file(vfs, "/mnt/b/only-a.txt").ok to be no
    expect SimVfs.vfs_read_file(vfs, "/mnt/b/only-b.txt").data to be "beta"
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/only-b.txt").ok to be no
    set replacement to SimVfs.tmpfs_mount(vfs, "/mnt/a")
    expect replacement.ok to be yes
    set vfs to replacement.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/only-a.txt").ok to be no
    set fresh_write to SimVfs.vfs_write_file(vfs, "/mnt/a/fresh.txt", "new")
    expect fresh_write.ok to be yes
    set vfs to fresh_write.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/fresh.txt").data to be "new"
    expect SimVfs.vfs_read_file(vfs, "/mnt/b/only-b.txt").data to be "beta"
end

test "tmpfs-vfs: tmpfs device nodes and unlink work through mounted VFS paths"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/dev").fs
    set mk to SimVfs.vfs_mkdev(vfs, "/mnt/dev/log", "log")
    expect mk.ok to be yes
    set vfs to mk.fs
    set st to SimVfs.vfs_stat(vfs, "/mnt/dev/log")
    expect st.ok to be yes
    expect st.kind to be "dev"
    set rm to SimVfs.vfs_unlink(vfs, "/mnt/dev/log")
    expect rm.ok to be yes
    set vfs to rm.fs
    expect SimVfs.vfs_lookup(vfs, "/mnt/dev/log").ok to be no
end

test "tmpfs-vfs: fd writes preserve suffixes, zero-fill past EOF and update offsets correctly"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/tmp").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/tmp/data.txt", "abcdef").fs
    set op to SimVfs.vfs_open(vfs, "/mnt/tmp/data.txt", 2)
    expect op.ok to be yes
    set vfs to op.fs
    set rd to SimVfs.vfs_read_fd(vfs, op.fd, 2)
    expect rd.ok to be yes
    expect rd.data to be "ab"
    expect rd.eof to be no
    set vfs to rd.fs
    set wr to SimVfs.vfs_write_fd(vfs, op.fd, "XY")
    expect wr.ok to be yes
    expect wr.offset to be 4
    set vfs to wr.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/tmp/data.txt").data to be "abXYef"
    set rd2 to SimVfs.vfs_read_fd(vfs, op.fd, 1)
    expect rd2.ok to be yes
    expect rd2.data to be "e"
    expect rd2.eof to be no
    set vfs to rd2.fs
    set rd_neg to SimVfs.vfs_read_fd(vfs, op.fd, -1)
    expect rd_neg.ok to be no
    expect rd_neg.reason to be "bad_length"
    set rd_float to SimVfs.vfs_read_fd(vfs, op.fd, 1.5)
    expect rd_float.ok to be no
    expect rd_float.reason to be "bad_length"
    set rd_huge to SimVfs.vfs_read_fd(vfs, op.fd, 9007199254740992)
    expect rd_huge.ok to be no
    expect rd_huge.reason to be "bad_length"
    set rd_long to SimVfs.vfs_read_fd(vfs, op.fd, 100)
    expect rd_long.ok to be yes
    expect rd_long.data to be "f"
    expect rd_long.eof to be yes
    set vfs to rd_long.fs
    set rd_zero to SimVfs.vfs_read_fd(vfs, op.fd, 0)
    expect rd_zero.ok to be yes
    expect rd_zero.data to be ""
    set vfs to rd_zero.fs
    set cl to SimVfs.vfs_close(vfs, op.fd)
    set vfs to cl.fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/tmp/hole.txt", "abc").fs
    set op2 to SimVfs.vfs_open(vfs, "/mnt/tmp/hole.txt", 2)
    set vfs to op2.fs
    set seek1 to SimVfs.vfs_seek(vfs, op2.fd, 5)
    expect seek1.ok to be yes
    set vfs to seek1.fs
    set wr2 to SimVfs.vfs_write_fd(vfs, op2.fd, "Z")
    expect wr2.ok to be yes
    expect wr2.offset to be 6
    set vfs to wr2.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/tmp/hole.txt").data to be bytes_text([97, 98, 99, 0, 0, 90])
    set st to SimVfs.vfs_stat(vfs, "/mnt/tmp/hole.txt")
    expect st.size to be 6
end

test "tmpfs-vfs: fd flags and file modes enforce read and write access without clobbering mode"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/rw.txt", "hello", 420).fs
    set wo to SimVfs.fs_open(fs, "/rw.txt", 1)
    expect wo.ok to be yes
    set fs to wo.fs
    set deny_read to SimVfs.fs_read_fd(fs, wo.fd, 1)
    expect deny_read.ok to be no
    expect deny_read.reason to be "not_readable"
    set fs to SimVfs.fs_close(fs, wo.fd).fs
    set ro to SimVfs.fs_open(fs, "/rw.txt", 0)
    expect ro.ok to be yes
    set fs to ro.fs
    set deny_write to SimVfs.fs_write_fd(fs, ro.fd, "x")
    expect deny_write.ok to be no
    expect deny_write.reason to be "not_writable"
    set fs to SimVfs.fs_close(fs, ro.fd).fs
    set fs to SimVfs.fs_write_file(fs, "/exec.bin", "run", 448).fs
    set up to SimVfs.fs_write_file(fs, "/exec.bin", "new", 420)
    expect up.ok to be yes
    set fs to up.fs
    set st to SimVfs.fs_stat(fs, "/exec.bin")
    expect st.mode to be 448
    expect SimVfs.fs_read_file(fs, "/exec.bin").data to be "new"
    set op to SimVfs.fs_open(fs, "/exec.bin", 2)
    expect op.ok to be yes
    set fs to op.fs
    set wr to SimVfs.fs_write_fd(fs, op.fd, "X")
    expect wr.ok to be yes
    set fs to wr.fs
    expect SimVfs.fs_stat(fs, "/exec.bin").mode to be 448
    set menu to SimVfs.fs_write_file(fs, "/readonly.txt", "secret", 292)
    expect menu.ok to be yes
    set fs to menu.fs
    expect SimVfs.fs_read_file(fs, "/readonly.txt").data to be "secret"
    set deny_open to SimVfs.fs_open(fs, "/readonly.txt", 1)
    expect deny_open.ok to be no
    expect deny_open.reason to be "not_writable"
    set deny_update to SimVfs.fs_write_file(fs, "/readonly.txt", "changed", 420)
    expect deny_update.ok to be no
    expect deny_update.reason to be "not_writable"
    expect SimVfs.fs_read_file(fs, "/readonly.txt").data to be "secret"
end

test "tmpfs-vfs: unlinked and remounted descriptors stay bound to their original inode"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/gone.txt", "old", 420).fs
    set op to SimVfs.fs_open(fs, "/gone.txt", 2)
    expect op.ok to be yes
    set fs to op.fs
    set fs to SimVfs.fs_unlink(fs, "/gone.txt").fs
    expect SimVfs.fs_read_file(fs, "/gone.txt").ok to be no
    expect fs.bytes_used to be 3
    expect fs.inodes_used to be 2
    set rd0 to SimVfs.fs_read_fd(fs, op.fd, 3)
    expect rd0.ok to be yes
    expect rd0.data to be "old"
    set fs to rd0.fs
    expect fs.bytes_used to be 3
    set seek0 to SimVfs.fs_seek(fs, op.fd, 0)
    expect seek0.ok to be yes
    set fs to seek0.fs
    set wr to SimVfs.fs_write_fd(fs, op.fd, "detached")
    expect wr.ok to be yes
    set fs to wr.fs
    expect SimVfs.fs_read_file(fs, "/gone.txt").ok to be no
    expect fs.bytes_used to be 8
    set seek1 to SimVfs.fs_seek(fs, op.fd, 0)
    set fs to seek1.fs
    set rd1 to SimVfs.fs_read_fd(fs, op.fd, 100)
    expect rd1.ok to be yes
    expect rd1.data to be "detached"
    set fs to rd1.fs
    set cl to SimVfs.fs_close(fs, op.fd)
    expect cl.ok to be yes
    set fs to cl.fs
    expect fs.bytes_used to be 0
    expect fs.inodes_used to be 1
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/file.txt", "first").fs
    set mop to SimVfs.vfs_open(vfs, "/mnt/a/file.txt", 2)
    expect mop.ok to be yes
    set vfs to mop.fs
    set vfs to SimVfs.vfs_mount(vfs, "/mnt/a", SimVfs.tmpfs_new()).fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/file.txt").ok to be no
    set mrd0 to SimVfs.vfs_read_fd(vfs, mop.fd, 5)
    expect mrd0.ok to be yes
    expect mrd0.data to be "first"
    set vfs to mrd0.fs
    set mwr to SimVfs.vfs_write_fd(vfs, mop.fd, "X")
    expect mwr.ok to be yes
    set vfs to mwr.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/file.txt").ok to be no
    set mseek to SimVfs.vfs_seek(vfs, mop.fd, 5)
    set vfs to mseek.fs
    set mwr2 to SimVfs.vfs_write_fd(vfs, mop.fd, "-tail")
    expect mwr2.ok to be yes
    set vfs to mwr2.fs
    set mseek2 to SimVfs.vfs_seek(vfs, mop.fd, 0)
    set vfs to mseek2.fs
    set mrd1 to SimVfs.vfs_read_fd(vfs, mop.fd, 100)
    expect mrd1.ok to be yes
    expect mrd1.data to be "first-tail"
end

test "tmpfs-vfs: paths reject nil empty NUL control overlong and overdeep inputs"
    import SimVfs
    expect SimVfs.normalize_path(nothing) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 0, 97])) to be ""
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.fs_mkdir(fs, nothing).reason to be "bad_path"
    expect SimVfs.fs_mkdir(fs, "").reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, nothing, "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, "", "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 0, 97]), "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, "/a\nb", "x", 420).reason to be "bad_path"
    set long_part to ""
    set i to 0
    while i < 65
        set long_part to long_part + "a"
        set i to i + 1
    end
    expect SimVfs.fs_write_file(fs, "/" + long_part, "x", 420).reason to be "path_too_long"
    set long_path to "/"
    set j to 0
    while j < 260
        set long_path to long_path + "a"
        set j to j + 1
    end
    expect SimVfs.fs_lookup(fs, long_path).reason to be "path_too_long"
    set deep to ""
    set k to 0
    while k < 33
        set deep to deep + "/d"
        set k to k + 1
    end
    expect SimVfs.fs_mkdir_p(fs, deep).reason to be "path_too_long"
    set vfs to SimVfs.vfs_new()
    set bad_mount to SimVfs.vfs_mount(vfs, "", SimVfs.tmpfs_new())
    expect bad_mount.ok to be no
    expect bad_mount.reason to be "bad_path"
    set root_mount to SimVfs.vfs_mount(vfs, "/", SimVfs.tmpfs_new())
    expect root_mount.ok to be no
    expect root_mount.reason to be "bad_path"
    expect SimVfs.vfs_lookup(vfs, "/").ok to be yes
    expect SimVfs.normalize_path("/../../x") to be "/x"
    expect SimVfs.normalize_path("/a/b/c/../../../../d") to be "/d"
    expect SimVfs.fs_write_file(fs, nothing, "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, "/ok.txt", nothing, 420).reason to be "bad_data"
    expect SimVfs.fs_write_file(fs, "/ok.txt", "x", -1).reason to be "bad_mode"
    expect SimVfs.fs_write_file(fs, "/ok.txt", "x", 1.5).reason to be "bad_mode"
end

test "tmpfs-vfs: invalid limits and numeric arguments fall back or fail safely"
    import SimVfs
    set fs_nil to SimVfs.tmpfs_new_with(nothing, nothing)
    expect fs_nil.max_bytes to be 1048576
    expect fs_nil.max_inodes to be 256
    set fs_neg to SimVfs.tmpfs_new_with(-10, -5)
    expect fs_neg.max_bytes to be 1048576
    expect fs_neg.max_inodes to be 256
    set fs_zero to SimVfs.tmpfs_new_with(0, 0)
    expect fs_zero.max_bytes to be 1048576
    set fs_huge to SimVfs.tmpfs_new_with(9007199254740991, 9007199254740991)
    expect fs_huge.max_bytes to be 1048576
    expect fs_huge.max_inodes to be 256
    set fs_float to SimVfs.tmpfs_new_with(10.5, 2.5)
    expect fs_float.max_bytes to be 1048576
    set table to SimVfs.new_fd_table(999999)
    expect table.limit to be 16
    expect length(table.slots) to be 16
    set tneg to SimVfs.new_fd_table(-4)
    expect tneg.limit to be 16
    expect SimVfs.fd_get(table, 1.5).reason to be "bad_fd"
    expect SimVfs.fd_get(table, nothing).reason to be "bad_fd"
    expect SimVfs.fd_get(table, 9007199254740992).reason to be "bad_fd"
    set fs2 to SimVfs.tmpfs_new()
    set fs2 to SimVfs.fs_write_file(fs2, "/n.txt", "abc", 420).fs
    set op to SimVfs.fs_open(fs2, "/n.txt", 2)
    set fs2 to op.fs
    expect SimVfs.fd_set_offset(fs2.fds, op.fd, -1).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs2.fds, op.fd, 1.5).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs2.fds, op.fd, nothing).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs2.fds, op.fd, 9007199254740992).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs2.fds, op.fd, 1073741825).reason to be "bad_offset"
    set edge_seek to SimVfs.fs_seek(fs2, op.fd, 1073741824)
    expect edge_seek.ok to be yes
    set fs2 to edge_seek.fs
    set edge_wr to SimVfs.fs_write_fd(fs2, op.fd, "x")
    expect edge_wr.ok to be no
    expect edge_wr.reason to be "no_space"
    expect edge_wr.fs.bytes_used to be 3
    expect SimVfs.fs_read_file(edge_wr.fs, "/n.txt").data to be "abc"
    expect SimVfs.fs_read_fd(fs2, op.fd, nothing).reason to be "bad_length"
end

test "tmpfs-vfs: UTF-8 byte quotas account encoded bytes and preserve content on failure"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(3, 8)
    set wr1 to SimVfs.fs_write_file(fs, "/a.txt", "\u00e9", 420)
    expect wr1.ok to be yes
    set fs to wr1.fs
    expect fs.bytes_used to be 2
    expect SimVfs.fs_stat(fs, "/a.txt").size to be 2
    set wr2 to SimVfs.fs_write_file(fs, "/b.txt", "\u4e2d", 420)
    expect wr2.ok to be no
    expect wr2.reason to be "no_space"
    set fs to wr2.fs
    expect fs.bytes_used to be 2
    set grow to SimVfs.fs_write_file(fs, "/a.txt", "\u00e9\u00e9", 420)
    expect grow.ok to be no
    expect grow.reason to be "no_space"
    set fs to grow.fs
    expect fs.bytes_used to be 2
    expect SimVfs.fs_read_file(fs, "/a.txt").data to be "\u00e9"
    set shrink to SimVfs.fs_write_file(fs, "/a.txt", "z", 420)
    expect shrink.ok to be yes
    set fs to shrink.fs
    expect fs.bytes_used to be 1
    expect SimVfs.fs_stat(fs, "/a.txt").size to be 1
end

test "tmpfs-vfs: tmpfs device nodes are accounted rejected for file I/O and reclaimed"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(4, 8)
    set mk to SimVfs.fs_mkdev(fs, "/devd", "uart", 438)
    expect mk.ok to be yes
    set fs to mk.fs
    expect fs.bytes_used to be 4
    expect SimVfs.fs_stat(fs, "/devd").size to be 4
    set rd to SimVfs.fs_read_file(fs, "/devd")
    expect rd.ok to be no
    expect rd.reason to be "is_dev"
    set wr to SimVfs.fs_write_file(fs, "/devd", "payload", 438)
    expect wr.ok to be no
    expect wr.reason to be "is_dev"
    expect fs.bytes_used to be 4
    set ub to SimVfs.fs_unlink(fs, "/devd")
    expect ub.ok to be yes
    set fs to ub.fs
    expect fs.bytes_used to be 0
    set small to SimVfs.tmpfs_new_with(3, 8)
    set too_big to SimVfs.fs_mkdev(small, "/big", "uart", 438)
    expect too_big.ok to be no
    expect too_big.reason to be "no_space"
    expect small.bytes_used to be 0
    set bad_t to SimVfs.fs_mkdev(fs, "/bad", nothing, 438)
    expect bad_t.ok to be no
    expect bad_t.reason to be "bad_target"
    set empty_t to SimVfs.fs_mkdev(fs, "/empty", "", 438)
    expect empty_t.ok to be no
    expect empty_t.reason to be "bad_target"
    set null_dev to SimVfs.fs_mkdev(fs, "/null", "null", 438)
    expect null_dev.ok to be yes
    set fs to null_dev.fs
    set nrd to SimVfs.fs_read_file(fs, "/null")
    expect nrd.ok to be yes
    expect nrd.data to be ""
    set nwr to SimVfs.fs_write_file(fs, "/null", "discard", 438)
    expect nwr.ok to be no
    expect nwr.reason to be "is_dev"
    expect fs.bytes_used to be 4
end

test "tmpfs-vfs: failed quota updates are atomic for files and descriptor offsets"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(4, 8)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abcd", 420).fs
    set before_next to fs.next_inode
    set failed_wr to SimVfs.fs_write_file(fs, "/a.txt", "abcdef", 420)
    expect failed_wr.ok to be no
    expect failed_wr.reason to be "no_space"
    expect failed_wr.fs.bytes_used to be 4
    expect failed_wr.fs.next_inode to be before_next
    expect SimVfs.fs_read_file(failed_wr.fs, "/a.txt").data to be "abcd"
    set fs to failed_wr.fs
    set op to SimVfs.fs_open(fs, "/a.txt", 2)
    set fs to op.fs
    set rd to SimVfs.fs_read_fd(fs, op.fd, 2)
    expect rd.data to be "ab"
    set fs to rd.fs
    set wfail to SimVfs.fs_write_fd(fs, op.fd, "123")
    expect wfail.ok to be no
    expect wfail.reason to be "no_space"
    expect wfail.fs.bytes_used to be 4
    expect SimVfs.fs_read_file(wfail.fs, "/a.txt").data to be "abcd"
    set rd2 to SimVfs.fs_read_fd(wfail.fs, op.fd, 2)
    expect rd2.data to be "cd"
    set inode_fs to SimVfs.tmpfs_new_with(64, 2)
    set c1 to SimVfs.fs_write_file(inode_fs, "/one", "1", 420)
    expect c1.ok to be yes
    set inode_fs to c1.fs
    set next_id to inode_fs.next_inode
    set c2 to SimVfs.fs_write_file(inode_fs, "/two", "2", 420)
    expect c2.ok to be no
    expect c2.reason to be "no_inodes"
    expect c2.fs.bytes_used to be 1
    expect c2.fs.inodes_used to be 2
    expect c2.fs.next_inode to be next_id
end

test "tmpfs-vfs: unlinked descriptors retain quota until last close and detached writes stay atomic"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(6, 8)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set op1 to SimVfs.fs_open(fs, "/a.txt", 2)
    set fs to op1.fs
    set op2 to SimVfs.fs_open(fs, "/a.txt", 2)
    set fs to op2.fs
    set fs to SimVfs.fs_unlink(fs, "/a.txt").fs
    expect fs.bytes_used to be 3
    expect fs.inodes_used to be 2
    set blocked to SimVfs.fs_write_file(fs, "/b.txt", "1234", 420)
    expect blocked.ok to be no
    expect blocked.reason to be "no_space"
    expect blocked.fs.bytes_used to be 3
    expect SimVfs.fs_read_file(blocked.fs, "/b.txt").ok to be no
    set fs to blocked.fs
    set wr1 to SimVfs.fs_write_fd(fs, op1.fd, "1234")
    expect wr1.ok to be yes
    set fs to wr1.fs
    expect fs.bytes_used to be 4
    set over to SimVfs.fs_write_fd(fs, op2.fd, "1234567")
    expect over.ok to be no
    expect over.reason to be "no_space"
    expect over.fs.bytes_used to be 4
    set rd2 to SimVfs.fs_read_fd(over.fs, op2.fd, 10)
    expect rd2.ok to be yes
    expect rd2.data to be "1234"
    set fs to rd2.fs
    set c1 to SimVfs.fs_close(fs, op1.fd)
    expect c1.ok to be yes
    set fs to c1.fs
    expect fs.bytes_used to be 4
    set c2 to SimVfs.fs_close(fs, op2.fd)
    expect c2.ok to be yes
    set fs to c2.fs
    expect fs.bytes_used to be 0
    expect fs.inodes_used to be 1
    set refill to SimVfs.fs_write_file(fs, "/b.txt", "1234", 420)
    expect refill.ok to be yes
    expect refill.fs.bytes_used to be 4
end

test "tmpfs-vfs: mounted unlink keeps descriptor quota until VFS close"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/q", 4, 8).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/q/gone.txt", "abc").fs
    set op to SimVfs.vfs_open(vfs, "/mnt/q/gone.txt", 2)
    expect op.ok to be yes
    set vfs to op.fs
    set rm to SimVfs.vfs_unlink(vfs, "/mnt/q/gone.txt")
    expect rm.ok to be yes
    set vfs to rm.fs
    set telemetry to SimVfs.tmpfs_usage(SimVfs.resolve_mount(vfs, "/mnt/q").fs)
    expect telemetry.bytes_used to be 3
    set blocked to SimVfs.vfs_write_file(vfs, "/mnt/q/new.txt", "1234")
    expect blocked.ok to be no
    expect blocked.reason to be "no_space"
    set vfs to blocked.fs
    set qseek to SimVfs.vfs_seek(vfs, op.fd, 3)
    expect qseek.ok to be yes
    set vfs to qseek.fs
    set wr to SimVfs.vfs_write_fd(vfs, op.fd, "d")
    expect wr.ok to be yes
    set vfs to wr.fs
    set after_wr to SimVfs.tmpfs_usage(SimVfs.resolve_mount(vfs, "/mnt/q").fs)
    expect after_wr.bytes_used to be 4
    set cl to SimVfs.vfs_close(vfs, op.fd)
    expect cl.ok to be yes
    set vfs to cl.fs
    set after_cl to SimVfs.tmpfs_usage(SimVfs.resolve_mount(vfs, "/mnt/q").fs)
    expect after_cl.bytes_used to be 0
    expect after_cl.inodes_used to be 1
end

test "tmpfs-vfs: device and file modes enforce permissions before device semantics"
    import SimVfs
    set devfs to SimVfs.devfs_new()
    set locked to SimVfs.fs_mkdev(devfs, "/dev/locked", "uart", 0)
    expect locked.ok to be yes
    set devfs to locked.fs
    expect SimVfs.fs_read_file(devfs, "/dev/locked").reason to be "not_readable"
    expect SimVfs.fs_write_file(devfs, "/dev/locked", "x", 438).reason to be "not_writable"
    expect SimVfs.fs_open(devfs, "/dev/locked", 0).reason to be "not_readable"
    expect SimVfs.fs_open(devfs, "/dev/locked", 1).reason to be "not_writable"
    expect SimVfs.fs_open(devfs, "/dev/locked", 2).reason to be "not_readable"
    set null_locked to SimVfs.fs_mkdev(devfs, "/dev/null_locked", "null", 0)
    expect null_locked.ok to be yes
    set devfs to null_locked.fs
    expect SimVfs.fs_read_file(devfs, "/dev/null_locked").reason to be "not_readable"
    expect SimVfs.fs_write_file(devfs, "/dev/null_locked", "x", 438).reason to be "not_writable"
    set zero_wr to SimVfs.fs_write_file(devfs, "/dev/null_wr", "", 438)
    expect zero_wr.ok to be yes
    set ro_null to SimVfs.fs_mkdev(devfs, "/dev/ro_null", "null", 292)
    expect ro_null.ok to be yes
    set devfs to ro_null.fs
    expect SimVfs.fs_read_file(devfs, "/dev/ro_null").ok to be yes
    expect SimVfs.fs_write_file(devfs, "/dev/ro_null", "x", 438).reason to be "not_writable"
    expect SimVfs.fs_open(devfs, "/dev/ro_null", 2).reason to be "not_writable"
    set wo_null to SimVfs.fs_mkdev(devfs, "/dev/wo_null", "null", 146)
    expect wo_null.ok to be yes
    set devfs to wo_null.fs
    expect SimVfs.fs_read_file(devfs, "/dev/wo_null").reason to be "not_readable"
    set wo_open to SimVfs.fs_open(devfs, "/dev/wo_null", 1)
    expect wo_open.ok to be yes
    set devfs to wo_open.fs
    set wo_wr to SimVfs.fs_write_fd(devfs, wo_open.fd, "discard")
    expect wo_wr.ok to be yes
    expect SimVfs.fs_read_fd(wo_wr.fs, wo_open.fd, 1).reason to be "not_readable"
    set fs to SimVfs.tmpfs_new()
    set mzero to SimVfs.fs_write_file(fs, "/zero.txt", "x", 0)
    expect mzero.ok to be yes
    set fs to mzero.fs
    expect SimVfs.fs_read_file(fs, "/zero.txt").reason to be "not_readable"
    expect SimVfs.fs_write_file(fs, "/zero.txt", "y", 420).reason to be "not_writable"
    expect SimVfs.fs_open(fs, "/zero.txt", 0).reason to be "not_readable"
    expect SimVfs.fs_open(fs, "/zero.txt", 1).reason to be "not_writable"
    set tmp_null to SimVfs.fs_mkdev(fs, "/null0", "null", 0)
    expect tmp_null.ok to be yes
    set fs to tmp_null.fs
    expect SimVfs.fs_read_file(fs, "/null0").reason to be "not_readable"
    expect SimVfs.fs_write_file(fs, "/null0", "x", 438).reason to be "not_writable"
end

test "tmpfs-vfs: sparse writes stay sparse and bounded reads avoid materialization"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(1073741824, 8)
    set fs to SimVfs.fs_write_file(fs, "/sparse.bin", "", 420).fs
    set op to SimVfs.fs_open(fs, "/sparse.bin", 2)
    expect op.ok to be yes
    set fs to op.fs
    set seek to SimVfs.fs_seek(fs, op.fd, 1073741823)
    expect seek.ok to be yes
    set fs to seek.fs
    set wr to SimVfs.fs_write_fd(fs, op.fd, "Z")
    expect wr.ok to be yes
    set fs to wr.fs
    expect fs.bytes_used to be 1073741824
    expect SimVfs.fs_stat(fs, "/sparse.bin").size to be 1073741824
    set too_big to SimVfs.fs_read_file(fs, "/sparse.bin")
    expect too_big.ok to be no
    expect too_big.reason to be "too_large"
    set seek2 to SimVfs.fs_seek(fs, op.fd, 1073741822)
    set fs to seek2.fs
    set tail to SimVfs.fs_read_fd(fs, op.fd, 8)
    expect tail.ok to be yes
    expect tail.data to be bytes_text([0, 90])
    expect tail.eof to be yes
    set seek3 to SimVfs.fs_seek(fs, op.fd, 0)
    set fs to seek3.fs
    set head to SimVfs.fs_read_fd(fs, op.fd, 4)
    expect head.ok to be yes
    expect head.data to be bytes_text([0, 0, 0, 0])
    expect head.eof to be no
    set next_inode to fs.next_inode
    set over to SimVfs.fs_write_file(fs, "/too.txt", "x", 420)
    expect over.ok to be no
    expect over.reason to be "no_space"
    expect over.fs.next_inode to be next_inode
    expect over.fs.bytes_used to be 1073741824
    set ramfs to SimVfs.vfs_new()
    set ramfs to SimVfs.fs_write_file(ramfs, "/ram.bin", "", 420).fs
    set rop to SimVfs.fs_open(ramfs, "/ram.bin", 2)
    set ramfs to rop.fs
    set rseek to SimVfs.vfs_seek(ramfs, rop.fd, 1073741823)
    expect rseek.ok to be yes
    set ramfs to rseek.fs
    set rwr to SimVfs.vfs_write_fd(ramfs, rop.fd, "Q")
    expect rwr.ok to be yes
    set ramfs to rwr.fs
    expect ramfs.bytes_used to be 0
    expect SimVfs.fs_read_file(ramfs, "/ram.bin").reason to be "too_large"
    set rtail_seek to SimVfs.vfs_seek(ramfs, rop.fd, 1073741823)
    set ramfs to rtail_seek.fs
    set rtail to SimVfs.vfs_read_fd(ramfs, rop.fd, 2)
    expect rtail.ok to be yes
    expect rtail.data to be "Q"
    expect rtail.eof to be yes
end

test "tmpfs-vfs: malformed filesystem records are rejected on operation and mount"
    import SimVfs
    set good to SimVfs.tmpfs_new()
    set good to SimVfs.fs_write_file(good, "/a.txt", "abc", 420).fs
    set bad_limit to good
    set bad_limit.max_bytes to 0
    expect SimVfs.fs_write_file(bad_limit, "/b.txt", "x", 420).reason to be "bad_fs"
    expect SimVfs.fs_lookup(bad_limit, "/a.txt").reason to be "bad_fs"
    expect SimVfs.tmpfs_usage(bad_limit).reason to be "bad_fs"
    set vfs to SimVfs.vfs_new()
    set mount_bad to SimVfs.fs_mount(vfs, "/mnt/bad", bad_limit)
    expect mount_bad.ok to be no
    expect mount_bad.reason to be "bad_fs"
    expect SimVfs.fs_mounted(mount_bad.fs, "/mnt/bad") to be no
    set bad_kind to good
    set r1 to bad_kind.root
    set r1.kind to "mystery"
    set bad_kind.root to r1
    expect SimVfs.fs_read_file(bad_kind, "/a.txt").reason to be "bad_fs"
    set bad_fds to good
    set bad_fds.fds to {}
    expect SimVfs.fs_open(bad_fds, "/a.txt", 0).reason to be "bad_fs"
    set bad_slot to good
    set t1 to bad_slot.fds
    set s1 to t1.slots
    set s1 to SimVfs.list_set(s1, 0, 7)
    set t1.slots to s1
    set bad_slot.fds to t1
    expect SimVfs.fs_open(bad_slot, "/a.txt", 0).reason to be "bad_fs"
    set bad_mounts to good
    set bad_mounts.mounts to []
    set m1 to {path: "./bad", fs: SimVfs.tmpfs_new()}
    set bad_mounts.mounts to push(bad_mounts.mounts, m1)
    expect SimVfs.fs_mount(vfs, "/mnt/bad2", bad_mounts).reason to be "bad_fs"
    set bad_blocks to good
    set r2 to bad_blocks.root
    set kids to r2.children
    set file_inode to kids[0]
    set blks to file_inode.blocks
    set blks to push(blks, {start: 1, data: "x"})
    set file_inode.blocks to blks
    set kids to SimVfs.list_set(kids, 0, file_inode)
    set r2.children to kids
    set bad_blocks.root to r2
    expect SimVfs.fs_read_file(bad_blocks, "/a.txt").reason to be "bad_fs"
    set bad_dup to good
    set r3 to bad_dup.root
    set kids3 to r3.children
    set dup_child to kids3[0]
    set kids3 to push(kids3, dup_child)
    set r3.children to kids3
    set bad_dup.root to r3
    expect SimVfs.fs_read_file(bad_dup, "/a.txt").reason to be "bad_fs"
    set empty_bad to {}
    expect SimVfs.fs_mount(vfs, "/mnt/empty", empty_bad).reason to be "bad_fs"
end

test "tmpfs-vfs: returned records are deeply detached from live filesystem state"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set snapshot to fs
    set r to snapshot.root
    set r.name to "hacked"
    set snapshot.root to r
    expect fs.root.name to be "/"
    set looked to SimVfs.fs_lookup(fs, "/a.txt")
    expect looked.ok to be yes
    set li to looked.inode
    set li.size to 99
    set li.data to "boom"
    set looked.inode to li
    set again to SimVfs.fs_lookup(fs, "/a.txt")
    expect again.inode.size to be 3
    expect SimVfs.fs_read_file(fs, "/a.txt").data to be "abc"
    set op to SimVfs.fs_open(fs, "/a.txt", 2)
    set base to op.fs
    set mutated to base
    set t to mutated.fds
    set slots to t.slots
    set ent to slots[op.fd]
    set ent.offset to 99
    set slots to SimVfs.list_set(slots, op.fd, ent)
    set t.slots to slots
    set mutated.fds to t
    expect SimVfs.fs_read_fd(base, op.fd, 1).data to be "a"
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/x.txt", "safe").fs
    set resolved to SimVfs.resolve_mount(vfs, "/mnt/a")
    expect resolved.mounted to be yes
    set mfs to resolved.fs
    set mr to mfs.root
    set mr.name to "bad"
    set mfs.root to mr
    expect SimVfs.resolve_mount(vfs, "/mnt/a").fs.root.name to be "/"
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/x.txt").data to be "safe"
end
