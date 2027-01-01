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
    set app_read to SimVfs.vfs_read_fd(vfs, app.fd, 4)
    expect app_read.ok to be no
    expect app_read.reason to be "not_readable"
    set seek_res to SimVfs.vfs_seek(vfs, app.fd, 0)
    expect seek_res.ok to be yes
    set vfs to seek_res.fs
    set app_read0 to SimVfs.vfs_read_fd(vfs, app.fd, 4)
    expect app_read0.ok to be no
    expect app_read0.reason to be "not_readable"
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

test "tmpfs-vfs: fd flags and file modes enforce read and write access and explicit overwrite mode changes"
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
    expect up.mode_changed to be yes
    set fs to up.fs
    set st to SimVfs.fs_stat(fs, "/exec.bin")
    expect st.mode to be 420
    expect SimVfs.fs_read_file(fs, "/exec.bin").data to be "new"
    set op to SimVfs.fs_open(fs, "/exec.bin", 2)
    expect op.ok to be yes
    set fs to op.fs
    set wr to SimVfs.fs_write_fd(fs, op.fd, "X")
    expect wr.ok to be yes
    set fs to wr.fs
    expect SimVfs.fs_stat(fs, "/exec.bin").mode to be 420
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
    expect SimVfs.normalize_path("/../../x") to be ""
    expect SimVfs.normalize_path("/a/b/c/../../../../d") to be ""
    expect SimVfs.normalize_path("/a/b/c/../../..") to be "/"
    expect SimVfs.path_parts("/../x") to be []
    expect SimVfs.fs_write_file(fs, nothing, "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, "/ok.txt", nothing, 420).reason to be "bad_data"
    expect SimVfs.fs_write_file(fs, "/ok.txt", "x", -1).reason to be "bad_mode"
    expect SimVfs.fs_write_file(fs, "/ok.txt", "x", 1.5).reason to be "bad_mode"
end

test "tmpfs-vfs: invalid limits and numeric arguments are rejected and fd table clamping is explicit"
    import SimVfs
    expect SimVfs.tmpfs_new_with(nothing, nothing) is nothing to be yes
    expect SimVfs.tmpfs_new_with(-10, -5) is nothing to be yes
    expect SimVfs.tmpfs_new_with(0, 0) is nothing to be yes
    expect SimVfs.tmpfs_new_with(0, 8) is nothing to be yes
    expect SimVfs.tmpfs_new_with(8, 0) is nothing to be yes
    expect SimVfs.tmpfs_new_with(9007199254740991, 9007199254740991) is nothing to be yes
    expect SimVfs.tmpfs_new_with(10.5, 2.5) is nothing to be yes
    expect SimVfs.tmpfs_new_with(1073741825, 1025) is nothing to be yes
    expect SimVfs.tmpfs_new_with(1073741824, 1025) is nothing to be yes
    expect SimVfs.tmpfs_new_with(1073741825, 1024) is nothing to be yes
    set valid_limits to SimVfs.tmpfs_new_with(1073741824, 1024)
    expect valid_limits.max_bytes to be 1073741824
    expect valid_limits.max_inodes to be 1024
    set vfs to SimVfs.tmpfs_mount(SimVfs.vfs_new(), "/mnt/ok").fs
    set bad_mount to SimVfs.tmpfs_mount_with(vfs, "/mnt/bad", 0, 8)
    expect bad_mount.ok to be no
    expect bad_mount.reason to be "bad_fs"
    expect SimVfs.vfs_lookup(bad_mount.fs, "/mnt/bad").ok to be no
    expect SimVfs.vfs_lookup(bad_mount.fs, "/mnt/ok").ok to be yes
    set bad_mount2 to SimVfs.tmpfs_mount_with(vfs, "/mnt/bad2", 8, 1025)
    expect bad_mount2.ok to be no
    expect bad_mount2.reason to be "bad_fs"
    // new_fd_table intentionally clamps malformed/out-of-range limits to MAX_FDS.
    set table to SimVfs.new_fd_table(999999)
    expect table.limit to be 16
    expect length(table.slots) to be 16
    set tneg to SimVfs.new_fd_table(-4)
    expect tneg.limit to be 16
    expect SimVfs.new_fd_table(1).limit to be 1
    expect length(SimVfs.new_fd_table(1).slots) to be 1
    expect SimVfs.new_fd_table(16).limit to be 16
    expect length(SimVfs.new_fd_table(16).slots) to be 16
    expect SimVfs.new_fd_table(0).limit to be 16
    expect SimVfs.new_fd_table(17).limit to be 16
    expect SimVfs.new_fd_table(1.5).limit to be 16
    expect SimVfs.new_fd_table(nothing).limit to be 16
    expect SimVfs.new_fd_table(yes).limit to be 16
    expect SimVfs.new_fd_table({limit: 4}).limit to be 16
    expect SimVfs.new_fd_table("4").limit to be 16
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
    expect fs.bytes_used to be 0
    expect fs.inodes_used to be 2
    expect SimVfs.fs_stat(fs, "/devd").size to be 0
    set rd to SimVfs.fs_read_file(fs, "/devd")
    expect rd.ok to be no
    expect rd.reason to be "is_dev"
    set wr to SimVfs.fs_write_file(fs, "/devd", "payload", 438)
    expect wr.ok to be no
    expect wr.reason to be "is_dev"
    expect fs.bytes_used to be 0
    expect fs.inodes_used to be 2
    set ub to SimVfs.fs_unlink(fs, "/devd")
    expect ub.ok to be yes
    set fs to ub.fs
    expect fs.bytes_used to be 0
    expect fs.inodes_used to be 1
    set small to SimVfs.tmpfs_new_with(3, 8)
    set tight_dev to SimVfs.fs_mkdev(small, "/big", "uart", 438)
    expect tight_dev.ok to be yes
    expect tight_dev.fs.bytes_used to be 0
    expect tight_dev.fs.inodes_used to be 2
    set full_inodes to SimVfs.tmpfs_new_with(8, 1)
    set inode_full to SimVfs.fs_mkdev(full_inodes, "/big", "uart", 438)
    expect inode_full.ok to be no
    expect inode_full.reason to be "no_inodes"
    expect full_inodes.bytes_used to be 0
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
    expect fs.bytes_used to be 0
    expect fs.inodes_used to be 2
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

test "tmpfs-vfs: detached fs updates validate records and reject malformed or duplicate matches"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 64, 16).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/gone.txt", "abc").fs
    set op to SimVfs.vfs_open(vfs, "/mnt/a/gone.txt", 2)
    expect op.ok to be yes
    set vfs to op.fs
    set unlinked to SimVfs.vfs_unlink(vfs, "/mnt/a/gone.txt")
    expect unlinked.ok to be yes
    set vfs to unlinked.fs
    set rem to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 16, 8)
    expect rem.ok to be yes
    set vfs to rem.fs
    expect length(vfs.detached) to be 1
    set det to vfs.detached[0]
    set detid to det.fs_id
    expect SimVfs.fs_valid(det) to be yes
    expect SimVfs.vfs_find_detached_by_id(vfs, detid).fs_id to be detid
    set good_upd to SimVfs.vfs_update_detached_fs(vfs, detid, det)
    expect good_upd.ok to be yes
    expect SimVfs.fs_valid(good_upd.fs) to be yes
    expect length(good_upd.fs.detached) to be 1
    expect good_upd.fs.detached[0].fs_id to be detid
    set wrong_fs to SimVfs.tmpfs_new_with(32, 8)
    set mismatch to SimVfs.vfs_update_detached_fs(vfs, detid, wrong_fs)
    expect mismatch.ok to be no
    expect mismatch.reason to be "bad_fs"
    expect SimVfs.fs_valid(mismatch.fs) to be yes
    set malformed_new to SimVfs.fs_echo(det)
    set malformed_new.max_bytes to 0
    set malformed_res to SimVfs.vfs_update_detached_fs(vfs, detid, malformed_new)
    expect malformed_res.ok to be no
    expect malformed_res.reason to be "bad_fs"
    expect SimVfs.fs_valid(malformed_res.fs) to be yes
    set missing_id to detid + 1000
    set missing_new to SimVfs.fs_echo(det)
    set missing_new.fs_id to missing_id
    expect SimVfs.fs_valid(missing_new) to be yes
    set missing_res to SimVfs.vfs_update_detached_fs(vfs, missing_id, missing_new)
    expect missing_res.ok to be no
    expect missing_res.reason to be "not_found"
    set dup_vfs to SimVfs.fs_echo(vfs)
    set dup_vfs.detached to push(dup_vfs.detached, det)
    set dup_res to SimVfs.vfs_update_detached_fs(dup_vfs, detid, det)
    expect dup_res.ok to be no
    expect dup_res.reason to be "bad_fs"
    set bad_vfs to SimVfs.fs_echo(vfs)
    set bad_vfs.detached to push(bad_vfs.detached, "bad")
    set bad_res to SimVfs.vfs_update_detached_fs(bad_vfs, detid, det)
    expect bad_res.ok to be no
    expect bad_res.reason to be "bad_fs"
    set many_dets to []
    set many_i to 0
    while many_i < 65
        set many_dets to push(many_dets, det)
        set many_i to many_i + 1
    end
    set many_vfs to SimVfs.fs_echo(vfs)
    set many_vfs.detached to many_dets
    expect SimVfs.vfs_update_detached_fs(many_vfs, detid, det).ok to be no
    expect SimVfs.vfs_find_detached_by_id(many_vfs, detid) is nothing to be yes
    expect SimVfs.vfs_fd_references_fs_id(many_vfs, detid) to be yes
    expect length(SimVfs.vfs_prune_detached(many_vfs).detached) to be 65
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
    expect ramfs.bytes_used to be 1073741824
    expect ramfs.bytes_peak to be 1073741824
    expect SimVfs.fs_read_file(ramfs, "/ram.bin").reason to be "too_large"
    set rtail_seek to SimVfs.vfs_seek(ramfs, rop.fd, 1073741823)
    set ramfs to rtail_seek.fs
    set rtail to SimVfs.vfs_read_fd(ramfs, rop.fd, 2)
    expect rtail.ok to be yes
    expect rtail.data to be "Q"
    expect rtail.eof to be yes
end

test "tmpfs-vfs: interior writes into extents larger than the materialization bound preserve tails"
    import SimVfs
    set big to "a"
    set big_i to 0
    while big_i < 20
        set big to big + big
        set big_i to big_i + 1
    end
    set big to big + "TAIL"
    expect length(bytes_from_text(big)) to be 1048580
    set fs to SimVfs.tmpfs_new_with(1073741824, 8)
    set fs to SimVfs.fs_write_file(fs, "/extent.bin", big, 420).fs
    expect fs.bytes_used to be 1048580
    set op to SimVfs.fs_open(fs, "/extent.bin", 2)
    expect op.ok to be yes
    set fs to op.fs
    set sk to SimVfs.fs_seek(fs, op.fd, 1048578)
    expect sk.ok to be yes
    set fs to sk.fs
    set wr to SimVfs.fs_write_fd(fs, op.fd, "Z")
    expect wr.ok to be yes
    set fs to wr.fs
    expect fs.bytes_used to be 1048580
    expect SimVfs.fs_stat(fs, "/extent.bin").size to be 1048580
    set tail_sk to SimVfs.fs_seek(fs, op.fd, 1048576)
    set fs to tail_sk.fs
    set tail_rd to SimVfs.fs_read_fd(fs, op.fd, 4)
    expect tail_rd.ok to be yes
    expect tail_rd.data to be "TAZL"
    expect tail_rd.eof to be yes
end

test "tmpfs-vfs: forged mount lists fail closed before concatenation and prefix matching"
    import SimVfs
    set base to SimVfs.vfs_new()
    set base to SimVfs.tmpfs_mount_with(base, "/mnt/a", 64, 16).fs
    set base to SimVfs.vfs_mkdir(base, "/mnt/a/dir").fs
    expect SimVfs.vfs_path_prepare(base, "/mnt/a/dir/../file").ok to be yes
    set bad_rel to SimVfs.fs_echo(base)
    set ms to bad_rel.mounts
    set m0 to ms[0]
    set m0.path to "./mnt/a"
    set ms to SimVfs.list_set(ms, 0, m0)
    set bad_rel.mounts to ms
    expect SimVfs.fs_valid(bad_rel) to be no
    set r1 to SimVfs.vfs_path_prepare(bad_rel, "/mnt/a/dir/../file")
    expect r1.ok to be no
    expect r1.reason to be "bad_path"
    set bad_root to SimVfs.fs_echo(base)
    set ms to bad_root.mounts
    set m0 to ms[0]
    set m0.path to "/"
    set ms to SimVfs.list_set(ms, 0, m0)
    set bad_root.mounts to ms
    expect SimVfs.vfs_path_prepare(bad_root, "/mnt/a/dir/../file").reason to be "bad_path"
    set bad_long to SimVfs.fs_echo(base)
    set ms to bad_long.mounts
    set m0 to ms[0]
    set longp to "/mnt/"
    set long_i to 0
    while long_i < 80
        set longp to longp + "a"
        set long_i to long_i + 1
    end
    set m0.path to longp
    set ms to SimVfs.list_set(ms, 0, m0)
    set bad_long.mounts to ms
    expect SimVfs.vfs_path_prepare(bad_long, "/mnt/a/dir/../file").reason to be "bad_path"
    set bad_type to SimVfs.fs_echo(base)
    set bad_type.mounts to push(bad_type.mounts, "bad")
    expect SimVfs.vfs_path_prepare(bad_type, "/mnt/a/dir/../file").reason to be "bad_path"
    set many_mounts to []
    set mm_i to 0
    while mm_i < 65
        set many_mounts to push(many_mounts, {path: "/mnt/a", fs: SimVfs.tmpfs_new()})
        set mm_i to mm_i + 1
    end
    set many_v to SimVfs.fs_echo(base)
    set many_v.mounts to many_mounts
    expect SimVfs.fs_valid(many_v) to be no
    expect SimVfs.vfs_path_prepare(many_v, "/mnt/a/dir/../file").reason to be "bad_path"
    expect SimVfs.vfs_fd_references_fs_id(many_v, 1) to be yes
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

test "tmpfs-vfs: directory modes enforce search list create unlink and mounted VFS access"
    import SimVfs
    set dfs to SimVfs.tmpfs_new()
    set dfs to SimVfs.fs_mkdir(dfs, "/locked").fs
    set dfs to SimVfs.fs_write_file(dfs, "/locked/inside.txt", "secret", 420).fs
    set dr to dfs.root
    set dkids to dr.children
    set dlocked to dkids[0]
    set dlocked.mode to 0
    set dkids to SimVfs.list_set(dkids, 0, dlocked)
    set dr.children to dkids
    set dfs.root to dr
    expect SimVfs.fs_lookup(dfs, "/locked").ok to be no
    expect SimVfs.fs_lookup(dfs, "/locked").reason to be "not_searchable"
    expect SimVfs.fs_list(dfs, "/locked").ok to be no
    expect SimVfs.fs_list(dfs, "/locked").reason to be "not_readable"
    expect SimVfs.fs_read_file(dfs, "/locked/inside.txt").reason to be "not_searchable"
    expect SimVfs.fs_open(dfs, "/locked/inside.txt", 0).reason to be "not_searchable"
    expect SimVfs.fs_write_file(dfs, "/locked/new.txt", "x", 420).reason to be "not_searchable"
    expect SimVfs.fs_mkdir(dfs, "/locked/sub").reason to be "not_searchable"
    expect SimVfs.fs_mkdev(dfs, "/locked/dev", "uart", 438).reason to be "not_searchable"
    expect SimVfs.fs_mkdir_p(dfs, "/locked/deep/leaf").reason to be "not_searchable"
    expect SimVfs.fs_unlink(dfs, "/locked/inside.txt").reason to be "not_searchable"
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.fs_mount(vfs, "/mnt/lock", dfs).fs
    expect SimVfs.vfs_lookup(vfs, "/mnt/lock/locked").reason to be "not_searchable"
    expect SimVfs.vfs_list(vfs, "/mnt/lock/locked").reason to be "not_readable"
    expect SimVfs.vfs_write_file(vfs, "/mnt/lock/locked/new.txt", "x").reason to be "not_searchable"
    expect SimVfs.vfs_unlink(vfs, "/mnt/lock/locked/inside.txt").reason to be "not_searchable"
    expect SimVfs.vfs_mkdir(vfs, "/mnt/lock/locked/sub").reason to be "not_searchable"
    set dr2 to dfs.root
    set dkids2 to dr2.children
    set dlocked2 to dkids2[0]
    set dlocked2.mode to 365
    set dkids2 to SimVfs.list_set(dkids2, 0, dlocked2)
    set dr2.children to dkids2
    set dfs.root to dr2
    expect SimVfs.fs_lookup(dfs, "/locked/inside.txt").ok to be yes
    set dlist to SimVfs.fs_list(dfs, "/locked")
    expect dlist.ok to be yes
    expect dlist.entries[0] to be "inside.txt"
    expect SimVfs.fs_write_file(dfs, "/locked/new.txt", "x", 420).reason to be "not_writable"
    expect SimVfs.fs_mkdir(dfs, "/locked/sub").reason to be "not_writable"
    expect SimVfs.fs_mkdev(dfs, "/locked/dev", "uart", 438).reason to be "not_writable"
    expect SimVfs.fs_mkdir_p(dfs, "/locked/deep/leaf").reason to be "not_writable"
    expect SimVfs.fs_unlink(dfs, "/locked/inside.txt").reason to be "not_writable"
    set vfs2 to SimVfs.vfs_new()
    set vfs2 to SimVfs.fs_mount(vfs2, "/mnt/ro", dfs).fs
    expect SimVfs.vfs_lookup(vfs2, "/mnt/ro/locked/inside.txt").ok to be yes
    expect SimVfs.vfs_list(vfs2, "/mnt/ro/locked").ok to be yes
    expect SimVfs.vfs_write_file(vfs2, "/mnt/ro/locked/new.txt", "x").reason to be "not_writable"
    expect SimVfs.vfs_unlink(vfs2, "/mnt/ro/locked/inside.txt").reason to be "not_writable"
    expect SimVfs.vfs_mkdir(vfs2, "/mnt/ro/locked/sub").reason to be "not_writable"
end

test "tmpfs-vfs: fs_id aliasing and duplicate mount ids are rejected across the whole tree"
    import SimVfs
    set av to SimVfs.vfs_new()
    set av to SimVfs.tmpfs_mount(av, "/mnt/a").fs
    set aliasfs to SimVfs.resolve_mount(av, "/mnt/a").fs
    set alias_mount to SimVfs.vfs_mount(av, "/mnt/b", aliasfs)
    expect alias_mount.ok to be no
    expect alias_mount.reason to be "bad_fs"
    set av to SimVfs.tmpfs_mount(av, "/mnt/a/sub").fs
    set outerfs to SimVfs.resolve_mount(av, "/mnt/a").fs
    set amounts to av.mounts
    set am0 to amounts[0]
    set am0fs to am0.fs
    set am0mts to am0fs.mounts
    set amsub to am0mts[0]
    set amsubfs to amsub.fs
    set amsubfs.fs_id to outerfs.fs_id
    set amsub.fs to amsubfs
    set am0mts to SimVfs.list_set(am0mts, 0, amsub)
    set am0fs.mounts to am0mts
    set am0.fs to am0fs
    set amounts to SimVfs.list_set(amounts, 0, am0)
    set badv to av
    set badv.mounts to amounts
    expect SimVfs.fs_write_file(badv, "/x.txt", "x", 420).reason to be "bad_fs"
    expect SimVfs.vfs_lookup(badv, "/mnt/a").reason to be "bad_fs"
end

test "tmpfs-vfs: nested mounts resolve recursively and remounts preserve submounts and container mountpoints"
    import SimVfs
    set nv to SimVfs.vfs_new()
    set nm1 to SimVfs.tmpfs_mount(nv, "/mnt/a")
    expect nm1.ok to be yes
    set nv to nm1.fs
    set nm2 to SimVfs.tmpfs_mount(nv, "/mnt/a/sub")
    expect nm2.ok to be yes
    set nv to nm2.fs
    set nv to SimVfs.vfs_write_file(nv, "/mnt/a/outer.txt", "outer").fs
    set nv to SimVfs.vfs_write_file(nv, "/mnt/a/sub/deep.txt", "deep").fs
    expect SimVfs.vfs_read_file(nv, "/mnt/a/outer.txt").data to be "outer"
    expect SimVfs.vfs_read_file(nv, "/mnt/a/sub/deep.txt").data to be "deep"
    expect SimVfs.vfs_lookup(nv, "/sub").ok to be no
    set containerfs to SimVfs.resolve_mount(nv, "/mnt/a").fs
    expect SimVfs.fs_lookup(containerfs, "/sub").ok to be yes
    expect SimVfs.fs_lookup(containerfs, "/outer.txt").ok to be yes
    set rem1 to SimVfs.tmpfs_mount(nv, "/mnt/a")
    expect rem1.ok to be yes
    set nv to rem1.fs
    expect SimVfs.vfs_read_file(nv, "/mnt/a/outer.txt").ok to be no
    expect SimVfs.vfs_read_file(nv, "/mnt/a/sub/deep.txt").data to be "deep"
    expect SimVfs.vfs_lookup(nv, "/sub").ok to be no
    set nv to SimVfs.vfs_write_file(nv, "/mnt/a/fresh.txt", "fresh").fs
    expect SimVfs.vfs_read_file(nv, "/mnt/a/fresh.txt").data to be "fresh"
    expect SimVfs.vfs_read_file(nv, "/mnt/a/sub/deep.txt").data to be "deep"
    set nv to SimVfs.tmpfs_mount(nv, "/mnt/a/sub/grand").fs
    set nv to SimVfs.vfs_write_file(nv, "/mnt/a/sub/grand/g.txt", "grand").fs
    expect SimVfs.vfs_read_file(nv, "/mnt/a/sub/grand/g.txt").data to be "grand"
    expect SimVfs.vfs_lookup(nv, "/grand").ok to be no
    set rem2 to SimVfs.tmpfs_mount(nv, "/mnt/a")
    expect rem2.ok to be yes
    set nv to rem2.fs
    expect SimVfs.vfs_read_file(nv, "/mnt/a/fresh.txt").ok to be no
    expect SimVfs.vfs_read_file(nv, "/mnt/a/sub/deep.txt").data to be "deep"
    expect SimVfs.vfs_read_file(nv, "/mnt/a/sub/grand/g.txt").data to be "grand"
    set pmfs to SimVfs.tmpfs_new()
    set pmfs to SimVfs.fs_mkdir(pmfs, "/locked").fs
    set pr to pmfs.root
    set pk to pr.children
    set pl to pk[0]
    set pl.mode to 365
    set pk to SimVfs.list_set(pk, 0, pl)
    set pr.children to pk
    set pmfs.root to pr
    set pv to SimVfs.vfs_new()
    set pv to SimVfs.fs_mount(pv, "/mnt/ro", pmfs).fs
    set denied_mount to SimVfs.tmpfs_mount(pv, "/mnt/ro/locked/sub")
    expect denied_mount.ok to be no
    expect denied_mount.reason to be "not_writable"
    expect SimVfs.vfs_lookup(denied_mount.fs, "/mnt/ro/locked/sub").ok to be no
    set pv2 to SimVfs.vfs_new()
    set pv2 to SimVfs.fs_write_file(pv2, "/plain", "x", 420).fs
    set over_file_mount to SimVfs.tmpfs_mount(pv2, "/plain")
    expect over_file_mount.ok to be no
    expect over_file_mount.reason to be "not_dir"
end

test "tmpfs-vfs: accounting overflow and malformed records are rejected with exact invariants"
    import SimVfs
    set bbase to SimVfs.tmpfs_new_with(10, 8)
    set bbase to SimVfs.fs_write_file(bbase, "/a", "abcd", 420).fs
    set b_zero to bbase
    set b_zero.bytes_used to 0
    expect SimVfs.fs_read_file(b_zero, "/a").reason to be "bad_fs"
    set b_hi to bbase
    set b_hi.bytes_used to 5
    expect SimVfs.fs_read_file(b_hi, "/a").reason to be "bad_fs"
    set b_pm to bbase
    set b_pm.bytes_peak to 11
    expect SimVfs.fs_read_file(b_pm, "/a").reason to be "bad_fs"
    set b_pu to bbase
    set b_pu.bytes_peak to 3
    expect SimVfs.fs_read_file(b_pu, "/a").reason to be "bad_fs"
    set b_il to bbase
    set b_il.inodes_used to 1
    expect SimVfs.fs_read_file(b_il, "/a").reason to be "bad_fs"
    set b_ih to bbase
    set b_ih.inodes_used to 3
    expect SimVfs.fs_read_file(b_ih, "/a").reason to be "bad_fs"
    set btry to SimVfs.tmpfs_new_with(10, 2)
    set btry to SimVfs.fs_write_file(btry, "/a", "a", 420).fs
    set b_imax to btry
    set b_imax.inodes_used to 3
    expect SimVfs.fs_read_file(b_imax, "/a").reason to be "bad_fs"
    set b_sm to bbase
    set b_sm.max_bytes to 3
    expect SimVfs.fs_read_file(b_sm, "/a").reason to be "bad_fs"
    set b_det to SimVfs.tmpfs_new_with(6, 8)
    set b_det to SimVfs.fs_write_file(b_det, "/a", "abc", 420).fs
    set b_op to SimVfs.fs_open(b_det, "/a", 2)
    set b_det to b_op.fs
    set b_det to SimVfs.fs_unlink(b_det, "/a").fs
    expect b_det.bytes_used to be 3
    expect b_det.inodes_used to be 2
    set b_bad_det to b_det
    set b_bad_det.bytes_used to 2
    expect SimVfs.fs_write_file(b_bad_det, "/b", "x", 420).reason to be "bad_fs"
    set ram to SimVfs.ramfs_new()
    expect ram.inodes_used to be 1
    set ram to SimVfs.fs_write_file(ram, "/r", "abc", 420).fs
    expect ram.inodes_used to be 2
    set ram_low to ram
    set ram_low.inodes_used to 1
    expect SimVfs.fs_read_file(ram_low, "/r").reason to be "bad_fs"
    set ram_bytes to ram
    set ram_bytes.bytes_used to 1
    expect SimVfs.fs_read_file(ram_bytes, "/r").reason to be "bad_fs"
    set ram_peak to ram
    set ram_peak.bytes_peak to 1
    expect SimVfs.fs_read_file(ram_peak, "/r").reason to be "bad_fs"
    set ovfs to SimVfs.tmpfs_new_with(10, 8)
    set ovfs.next_inode to 9007199254740991
    expect SimVfs.fs_lookup(ovfs, "/").ok to be yes
    set ov_mkdir to SimVfs.fs_mkdir(ovfs, "/d")
    expect ov_mkdir.ok to be no
    expect ov_mkdir.reason to be "no_inodes"
    expect ov_mkdir.fs.next_inode to be 9007199254740991
    expect ov_mkdir.fs.inodes_used to be 1
    set ov_write to SimVfs.fs_write_file(ovfs, "/f", "x", 420)
    expect ov_write.ok to be no
    expect ov_write.reason to be "no_inodes"
    set ov_dev to SimVfs.fs_mkdev(ovfs, "/devx", "uart", 438)
    expect ov_dev.ok to be no
    expect ov_dev.reason to be "no_inodes"
    set ov_mp to SimVfs.fs_mkdir_p(ovfs, "/a/b")
    expect ov_mp.ok to be no
    expect ov_mp.reason to be "no_inodes"
    set extfs to SimVfs.tmpfs_new_with(1073741824, 8)
    set extfs to SimVfs.fs_write_file(extfs, "/e", "a", 420).fs
    set er to extfs.root
    set ek to er.children
    set ei to ek[0]
    set eblocks to []
    set ecount to 0
    while ecount < 1025
        set eblocks to push(eblocks, {start: ecount, data: "a"})
        set ecount to ecount + 1
    end
    set ei.blocks to eblocks
    set ei.size to 1025
    set ek to SimVfs.list_set(ek, 0, ei)
    set er.children to ek
    set extfs.root to er
    expect SimVfs.fs_read_file(extfs, "/e").reason to be "bad_fs"
end

test "tmpfs-vfs: path helpers and str_slice validate arguments and preserve UTF-8 boundaries"
    import SimVfs
    expect SimVfs.normalize_path("") to be ""
    expect SimVfs.normalize_path(nothing) to be ""
    expect SimVfs.path_parent("") to be ""
    expect SimVfs.path_basename("") to be ""
    expect SimVfs.path_join("/a/b", "c") to be "/a/b/c"
    expect SimVfs.path_join("/", "dev") to be "/dev"
    expect SimVfs.path_join("/a/b", "../c") to be ""
    expect SimVfs.path_join("/a/b", "..") to be ""
    expect SimVfs.path_join("/a/b", "/c") to be ""
    expect SimVfs.path_join("/a/b", "x/../y") to be ""
    expect SimVfs.path_join("/a/b", "") to be ""
    expect SimVfs.path_join("/a/b", nothing) to be ""
    expect SimVfs.path_join(nothing, "c") to be ""
    expect SimVfs.path_join("/a/b", ".") to be ""
    expect SimVfs.path_join("/a/b", "..") to be ""
    expect SimVfs.path_join("/a/b", "/") to be ""
    expect SimVfs.path_join("/a/b", "sub/file") to be ""
    expect SimVfs.path_join("/a/b", "sub//file") to be ""
    expect SimVfs.path_join("/a/b", "./c") to be ""
    expect SimVfs.path_join("/a/b", "c/") to be ""
    expect SimVfs.str_slice(nothing, 0, 1) to be ""
    expect SimVfs.str_slice("abc", nothing, 1) to be ""
    expect SimVfs.str_slice("abc", 0, nothing) to be ""
    expect SimVfs.str_slice("abc", 1.5, 1) to be ""
    expect SimVfs.str_slice("abc", 0, 1.5) to be ""
    expect SimVfs.str_slice("abc", -1, 1) to be ""
    expect SimVfs.str_slice("abc", 0, -1) to be ""
    expect SimVfs.str_slice("abc", 9007199254740992, 1) to be ""
    expect SimVfs.str_slice("abc", 0, 9007199254740992) to be ""
    expect SimVfs.str_slice("abcdef", 2, 3) to be "cde"
    expect SimVfs.str_slice("abc", 5, 1) to be ""
    expect SimVfs.str_slice("abc", 0, 0) to be ""
    expect SimVfs.str_slice("éx", 0, 2) to be "é"
    expect SimVfs.str_slice("éx", 2, 1) to be "x"
    expect SimVfs.str_slice("éx", 0, 3) to be "éx"
    expect SimVfs.str_slice("éx", 1, 1) to be ""
    expect SimVfs.str_slice("éx", 0, 1) to be ""
end

test "tmpfs-vfs: two mounted descriptors track grow shrink unlink quota and last-close reclaim"
    import SimVfs
    set tv to SimVfs.vfs_new()
    set tm to SimVfs.tmpfs_mount_with(tv, "/mnt/two", 6, 8)
    expect tm.ok to be yes
    set tv to tm.fs
    set tv to SimVfs.vfs_write_file(tv, "/mnt/two/f.txt", "abc").fs
    set fop1 to SimVfs.vfs_open(tv, "/mnt/two/f.txt", 2)
    set tv to fop1.fs
    set fop2 to SimVfs.vfs_open(tv, "/mnt/two/f.txt", 2)
    set tv to fop2.fs
    set f1seek to SimVfs.vfs_seek(tv, fop1.fd, 3)
    set tv to f1seek.fs
    set f1wr to SimVfs.vfs_write_fd(tv, fop1.fd, "de")
    expect f1wr.ok to be yes
    set tv to f1wr.fs
    set tusage1 to SimVfs.tmpfs_usage(SimVfs.resolve_mount(tv, "/mnt/two").fs)
    expect tusage1.bytes_used to be 5
    set f2rd to SimVfs.vfs_read_fd(tv, fop2.fd, 10)
    expect f2rd.ok to be yes
    expect f2rd.data to be "abcde"
    set tv to f2rd.fs
    set f2seek to SimVfs.vfs_seek(tv, fop2.fd, 0)
    set tv to f2seek.fs
    set f2wr to SimVfs.vfs_write_fd(tv, fop2.fd, "123456")
    expect f2wr.ok to be yes
    set tv to f2wr.fs
    set tusage2 to SimVfs.tmpfs_usage(SimVfs.resolve_mount(tv, "/mnt/two").fs)
    expect tusage2.bytes_used to be 6
    set f1seek_b to SimVfs.vfs_seek(tv, fop1.fd, 0)
    set tv to f1seek_b.fs
    set f1rd to SimVfs.vfs_read_fd(tv, fop1.fd, 10)
    expect f1rd.data to be "123456"
    set tv to f1rd.fs
    set shrink to SimVfs.vfs_write_file(tv, "/mnt/two/f.txt", "xy")
    expect shrink.ok to be yes
    set tv to shrink.fs
    set tusage3 to SimVfs.tmpfs_usage(SimVfs.resolve_mount(tv, "/mnt/two").fs)
    expect tusage3.bytes_used to be 2
    expect tusage3.inodes_used to be 2
    set f1s0 to SimVfs.vfs_seek(tv, fop1.fd, 0)
    set tv to f1s0.fs
    set f1rd2 to SimVfs.vfs_read_fd(tv, fop1.fd, 10)
    expect f1rd2.data to be "xy"
    set tv to f1rd2.fs
    set f2s0 to SimVfs.vfs_seek(tv, fop2.fd, 0)
    set tv to f2s0.fs
    set f2rd2 to SimVfs.vfs_read_fd(tv, fop2.fd, 10)
    expect f2rd2.data to be "xy"
    set tv to f2rd2.fs
    set f1seek2 to SimVfs.vfs_seek(tv, fop1.fd, 2)
    set tv to f1seek2.fs
    set f1wr2 to SimVfs.vfs_write_fd(tv, fop1.fd, "zz")
    expect f1wr2.ok to be yes
    set tv to f1wr2.fs
    set tusage4 to SimVfs.tmpfs_usage(SimVfs.resolve_mount(tv, "/mnt/two").fs)
    expect tusage4.bytes_used to be 4
    set f2s_after_grow to SimVfs.vfs_seek(tv, fop2.fd, 0)
    set tv to f2s_after_grow.fs
    set f2rd3 to SimVfs.vfs_read_fd(tv, fop2.fd, 10)
    expect f2rd3.data to be "xyzz"
    set tv to f2rd3.fs
    set trm to SimVfs.vfs_unlink(tv, "/mnt/two/f.txt")
    expect trm.ok to be yes
    set tv to trm.fs
    set f2seek2 to SimVfs.vfs_seek(tv, fop2.fd, 0)
    set tv to f2seek2.fs
    set over_grow to SimVfs.vfs_write_fd(tv, fop2.fd, "1234567")
    expect over_grow.ok to be no
    expect over_grow.reason to be "no_space"
    expect over_grow.fs.bytes_used to be 0
    set tv to over_grow.fs
    set fa_s0 to SimVfs.vfs_seek(tv, fop1.fd, 0)
    set tv to fa_s0.fs
    set rd_after_fail to SimVfs.vfs_read_fd(tv, fop1.fd, 10)
    expect rd_after_fail.ok to be yes
    expect rd_after_fail.data to be "xyzz"
    set tv to rd_after_fail.fs
    set tc1 to SimVfs.vfs_close(tv, fop1.fd)
    expect tc1.ok to be yes
    set tv to tc1.fs
    set tus_still to SimVfs.tmpfs_usage(SimVfs.resolve_mount(tv, "/mnt/two").fs)
    expect tus_still.bytes_used to be 4
    expect tus_still.inodes_used to be 2
    set tc2 to SimVfs.vfs_close(tv, fop2.fd)
    expect tc2.ok to be yes
    set tv to tc2.fs
    set tus_done to SimVfs.tmpfs_usage(SimVfs.resolve_mount(tv, "/mnt/two").fs)
    expect tus_done.bytes_used to be 0
    expect tus_done.inodes_used to be 1
    set refill to SimVfs.vfs_write_file(tv, "/mnt/two/new.txt", "123456")
    expect refill.ok to be yes
    set tv to refill.fs
    expect SimVfs.vfs_read_file(tv, "/mnt/two/new.txt").data to be "123456"
end

test "tmpfs-vfs: device targets enforce a strict ASCII device-name grammar"
    import SimVfs
    set devfs to SimVfs.devfs_new()
    expect devfs.bytes_used to be 0
    expect devfs.inodes_used to be 4
    expect SimVfs.fs_mkdev(devfs, "/dev/slash", "/", 438).reason to be "bad_target"
    expect SimVfs.fs_mkdev(devfs, "/dev/dotdot", "..", 438).reason to be "bad_target"
    expect SimVfs.fs_mkdev(devfs, "/dev/dot", "a.b", 438).reason to be "bad_target"
    expect SimVfs.fs_mkdev(devfs, "/dev/colon", "a:b", 438).reason to be "bad_target"
    expect SimVfs.fs_mkdev(devfs, "/dev/space", "uart 0", 438).reason to be "bad_target"
    expect SimVfs.fs_mkdev(devfs, "/dev/empty", "", 438).reason to be "bad_target"
    expect SimVfs.fs_mkdev(devfs, "/dev/c1", bytes_text([117, 97, 114, 116, 194, 133]), 438).reason to be "bad_target"
    expect SimVfs.fs_mkdev(devfs, "/dev/bidi", bytes_text([117, 97, 114, 116, 226, 128, 174]), 438).reason to be "bad_target"
    set long_target to ""
    set i to 0
    while i < 64
        set long_target to long_target + "a"
        set i to i + 1
    end
    expect SimVfs.fs_mkdev(devfs, "/dev/long", long_target, 438).reason to be "bad_target"
    set ok1 to SimVfs.fs_mkdev(devfs, "/dev/tty0", "tty0", 438)
    expect ok1.ok to be yes
    set ok2 to SimVfs.fs_mkdev(ok1.fs, "/dev/my-dev_1", "my-dev_1", 438)
    expect ok2.ok to be yes
    set bad_tree to ok2.fs
    set br to bad_tree.root
    set bdevdir to br.children[0]
    set bdev to bdevdir.children[0]
    set bdev.target to "a/b"
    set bkids to SimVfs.list_set(bdevdir.children, 0, bdev)
    set bdevdir.children to bkids
    set brkids to SimVfs.list_set(br.children, 0, bdevdir)
    set br.children to brkids
    set bad_tree.root to br
    expect SimVfs.fs_read_file(bad_tree, "/dev/tty0").reason to be "bad_fs"
end

test "tmpfs-vfs: paths reject C1 bidi line-separator and spoofing controls"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.normalize_path(bytes_text([47, 97, 194, 133])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 216, 156])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 142])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 174])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 129, 166])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 168])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 169])) to be ""
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 194, 133]), "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 226, 128, 174]), "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 226, 128, 168]), "x", 420).reason to be "bad_path"
    set ok to SimVfs.fs_write_file(fs, "/ok.txt", "x", 420)
    expect ok.ok to be yes
end

test "tmpfs-vfs: non-tmpfs filesystems track cumulative storage and inode accounting"
    import SimVfs
    set ramfs to SimVfs.ramfs_new()
    set ramfs to SimVfs.fs_write_file(ramfs, "/a.bin", "hello", 420).fs
    expect ramfs.bytes_used to be 5
    expect ramfs.bytes_peak to be 5
    expect ramfs.inodes_used to be 2
    set ramfs to SimVfs.fs_write_file(ramfs, "/a.bin", "abc", 420).fs
    expect ramfs.bytes_used to be 3
    expect ramfs.bytes_peak to be 5
    expect ramfs.inodes_used to be 2
    set ramfs to SimVfs.fs_mkdir(ramfs, "/d").fs
    expect ramfs.inodes_used to be 3
    set ramfs to SimVfs.fs_unlink(ramfs, "/a.bin").fs
    expect ramfs.bytes_used to be 0
    expect ramfs.bytes_peak to be 5
    expect ramfs.inodes_used to be 2
    set bad_bytes to ramfs
    set bad_bytes_bytes to bad_bytes.bytes_used
    set bad_bytes.bytes_used to 1
    expect SimVfs.fs_lookup(bad_bytes, "/d").reason to be "bad_fs"
    set limfs to SimVfs.ramfs_new()
    set limfs to SimVfs.fs_write_file(limfs, "/a.txt", "1234", 420).fs
    set limfs.max_bytes to 4
    expect SimVfs.fs_write_file(limfs, "/b.txt", "x", 420).reason to be "no_space"
    set limfs.max_inodes to 2
    expect SimVfs.fs_write_file(limfs, "/c.txt", "", 420).reason to be "no_inodes"
    set tarfs to SimVfs.tarfs_new("a.txt:hello\nb.txt:xy")
    expect tarfs.bytes_used to be 7
    expect tarfs.inodes_used to be 3
    set vfs to SimVfs.vfs_new()
    expect vfs.bytes_used to be 0
    expect vfs.inodes_used to be 3
    set vfs to SimVfs.vfs_write_file(vfs, "/x.txt", "abc").fs
    expect vfs.bytes_used to be 3
    expect vfs.inodes_used to be 4
end

test "tmpfs-vfs: descriptor metadata is validated even when unmounted or mounted"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set op to SimVfs.fs_open(fs, "/a.txt", 2)
    expect op.ok to be yes
    set base to op.fs
    set bad1 to base
    set t1 to bad1.fds
    set slots1 to t1.slots
    set ent1 to slots1[op.fd]
    set ent1.mount_path to "/mnt/forged"
    set slots1 to SimVfs.list_set(slots1, op.fd, ent1)
    set t1.slots to slots1
    set bad1.fds to t1
    expect SimVfs.fs_read_fd(bad1, op.fd, 1).reason to be "bad_fs"
    set bad2 to base
    set t2 to bad2.fds
    set slots2 to t2.slots
    set ent2 to slots2[op.fd]
    set ent2.rel_path to "/other.txt"
    set slots2 to SimVfs.list_set(slots2, op.fd, ent2)
    set t2.slots to slots2
    set bad2.fds to t2
    expect SimVfs.fs_read_fd(bad2, op.fd, 1).reason to be "bad_fs"
    set bad3 to base
    set t3 to bad3.fds
    set slots3 to t3.slots
    set ent3 to slots3[op.fd]
    set ent3.rel_path to "a/../a.txt"
    set slots3 to SimVfs.list_set(slots3, op.fd, ent3)
    set t3.slots to slots3
    set bad3.fds to t3
    expect SimVfs.fs_read_fd(bad3, op.fd, 1).reason to be "bad_fs"
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/x.txt", "xyz").fs
    set vop to SimVfs.vfs_open(vfs, "/mnt/a/x.txt", 2)
    expect vop.ok to be yes
    set vbase to vop.fs
    set mbad1 to vbase
    set mt1 to mbad1.fds
    set mslots1 to mt1.slots
    set ment1 to mslots1[vop.fd]
    set ment1.mount_path to "mnt/a"
    set mslots1 to SimVfs.list_set(mslots1, vop.fd, ment1)
    set mt1.slots to mslots1
    set mbad1.fds to mt1
    expect SimVfs.vfs_read_fd(mbad1, vop.fd, 1).reason to be "bad_fs"
    set mbad2 to vbase
    set mt2 to mbad2.fds
    set mslots2 to mt2.slots
    set ment2 to mslots2[vop.fd]
    set ment2.rel_path to "x.txt"
    set mslots2 to SimVfs.list_set(mslots2, vop.fd, ment2)
    set mt2.slots to mslots2
    set mbad2.fds to mt2
    expect SimVfs.vfs_read_fd(mbad2, vop.fd, 1).reason to be "bad_fs"
    set mbad3 to vbase
    set mt3 to mbad3.fds
    set mslots3 to mt3.slots
    set ment3 to mslots3[vop.fd]
    set ment3.rel_path to "/../x.txt"
    set mslots3 to SimVfs.list_set(mslots3, vop.fd, ment3)
    set mt3.slots to mslots3
    set mbad3.fds to mt3
    expect SimVfs.vfs_read_fd(mbad3, vop.fd, 1).reason to be "bad_fs"
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/y.txt", "other").fs
    set mbad4 to vbase
    set mt4 to mbad4.fds
    set mslots4 to mt4.slots
    set ment4 to mslots4[vop.fd]
    set ment4.path to "/mnt/a/y.txt"
    set ment4.rel_path to "/y.txt"
    set mslots4 to SimVfs.list_set(mslots4, vop.fd, ment4)
    set mt4.slots to mslots4
    set mbad4.fds to mt4
    expect SimVfs.vfs_read_fd(mbad4, vop.fd, 1).reason to be "bad_fs"
    set mbad5 to vbase
    set mt5 to mbad5.fds
    set mslots5 to mt5.slots
    set ment5 to mslots5[vop.fd]
    set ment5.path to "/mnt/a/missing.txt"
    set ment5.rel_path to "/missing.txt"
    set mslots5 to SimVfs.list_set(mslots5, vop.fd, ment5)
    set mt5.slots to mslots5
    set mbad5.fds to mt5
    expect SimVfs.vfs_read_fd(mbad5, vop.fd, 1).reason to be "bad_fs"
    set mbad6 to vbase
    set mt6 to mbad6.fds
    set mslots6 to mt6.slots
    set ment6 to mslots6[vop.fd]
    set ment6.path to "/mnt/a/other-dead.txt"
    set ment6.rel_path to "/other-dead.txt"
    set ment6.inode to SimVfs.list_set([], 0, 0)
    set mslots6 to SimVfs.list_set(mslots6, vop.fd, ment6)
    set mt6.slots to mslots6
    set mbad6.fds to mt6
    expect SimVfs.vfs_read_fd(mbad6, vop.fd, 1).reason to be "bad_fs"
end

test "tmpfs-vfs: mountpoints must exist and be directories in the host filesystem"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    set bad_path_vfs to vfs
    set bm to bad_path_vfs.mounts
    set bm0 to bm[0]
    set bm0.path to "/mnt/missing"
    set bm to SimVfs.list_set(bm, 0, bm0)
    set bad_path_vfs.mounts to bm
    expect SimVfs.vfs_lookup(bad_path_vfs, "/mnt/a").reason to be "bad_fs"
    set bad_node_vfs to vfs
    set r to bad_node_vfs.root
    set kids to r.children
    set mnt to kids[1]
    set mkids to mnt.children
    set mnt_a to mkids[0]
    set mnt_a.kind to "file"
    set mkids to SimVfs.list_set(mkids, 0, mnt_a)
    set mnt.children to mkids
    set kids to SimVfs.list_set(kids, 1, mnt)
    set r.children to kids
    set bad_node_vfs.root to r
    expect SimVfs.vfs_read_file(bad_node_vfs, "/mnt/a/x").reason to be "bad_fs"
end

test "tmpfs-vfs: large sparse reads reject materialization and root directory permissions are enforced"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(2100000, 8)
    set fs to SimVfs.fs_write_file(fs, "/big.bin", "", 420).fs
    set op to SimVfs.fs_open(fs, "/big.bin", 2)
    expect op.ok to be yes
    set fs to op.fs
    set seek to SimVfs.fs_seek(fs, op.fd, 2097152)
    expect seek.ok to be yes
    set fs to seek.fs
    set wr to SimVfs.fs_write_fd(fs, op.fd, "Z")
    expect wr.ok to be yes
    set fs to wr.fs
    expect SimVfs.fs_stat(fs, "/big.bin").size to be 2097153
    set before to SimVfs.fs_read_file(fs, "/big.bin")
    expect before.ok to be no
    expect before.reason to be "too_large"
    set tail_seek to SimVfs.fs_seek(fs, op.fd, 2097152)
    set tail_fs to tail_seek.fs
    set tail to SimVfs.fs_read_fd(tail_fs, op.fd, 1)
    expect tail.ok to be yes
    expect tail.data to be "Z"
    expect SimVfs.fs_read_file(fs, nothing).reason to be "bad_path"
    set dfs to SimVfs.tmpfs_new()
    set dfs to SimVfs.fs_write_file(dfs, "/a.txt", "abc", 420).fs
    set r to dfs.root
    set r.mode to 0
    set dfs.root to r
    expect SimVfs.fs_lookup(dfs, "/").reason to be "not_searchable"
    expect SimVfs.fs_read_file(dfs, "/a.txt").reason to be "not_searchable"
    expect SimVfs.fs_list(dfs, "/").reason to be "not_readable"
    set r2 to dfs.root
    set r2.mode to 493
    set dfs.root to r2
    expect SimVfs.fs_lookup(dfs, "/").ok to be yes
    expect SimVfs.fs_read_file(dfs, "/a.txt").data to be "abc"
end

test "tmpfs-vfs: open descriptors remain valid after directory permission loss"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_mkdir(fs, "/locked").fs
    set fs to SimVfs.fs_write_file(fs, "/locked/f.txt", "abc", 420).fs
    set op to SimVfs.fs_open(fs, "/locked/f.txt", 2)
    expect op.ok to be yes
    set fs to op.fs
    set root to fs.root
    set kids to root.children
    set locked to kids[0]
    set locked.mode to 0
    set kids to SimVfs.list_set(kids, 0, locked)
    set root.children to kids
    set fs.root to root
    set wr to SimVfs.fs_write_fd(fs, op.fd, "XYZ")
    expect wr.ok to be yes
    set fs to wr.fs
    set sk to SimVfs.fs_seek(fs, op.fd, 0)
    expect sk.ok to be yes
    set fs to sk.fs
    set rd to SimVfs.fs_read_fd(fs, op.fd, 3)
    expect rd.ok to be yes
    expect rd.data to be "XYZ"
    set fs to rd.fs
    expect SimVfs.fs_read_file(fs, "/locked/f.txt").reason to be "not_searchable"
    expect SimVfs.fs_write_file(fs, "/locked/new.txt", "x", 420).reason to be "not_searchable"
    set cl to SimVfs.fs_close(fs, op.fd)
    expect cl.ok to be yes
    expect cl.fs.inodes_used to be 3
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/f.txt", "abc").fs
    set mop to SimVfs.vfs_open(vfs, "/mnt/a/f.txt", 2)
    expect mop.ok to be yes
    set vfs to mop.fs
    set mounts to vfs.mounts
    set m0 to mounts[0]
    set mfs to m0.fs
    set mr to mfs.root
    set mr.mode to 0
    set mfs.root to mr
    set m0.fs to mfs
    set mounts to SimVfs.list_set(mounts, 0, m0)
    set vfs.mounts to mounts
    set mwr to SimVfs.vfs_write_fd(vfs, mop.fd, "Q")
    expect mwr.ok to be yes
    set vfs to mwr.fs
    set msk to SimVfs.vfs_seek(vfs, mop.fd, 0)
    expect msk.ok to be yes
    set vfs to msk.fs
    set mrd to SimVfs.vfs_read_fd(vfs, mop.fd, 3)
    expect mrd.ok to be yes
    expect mrd.data to be "Qbc"
    set vfs to mrd.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/f.txt").reason to be "not_searchable"
    set mcl to SimVfs.vfs_close(vfs, mop.fd)
    expect mcl.ok to be yes
end

test "tmpfs-vfs: mount replacement skips colliding preserved submounts deterministically"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a/sub").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/sub/old.txt", "old").fs
    set tmp to SimVfs.vfs_new()
    set tmp to SimVfs.tmpfs_mount(tmp, "/mnt/x").fs
    set tmp to SimVfs.tmpfs_mount(tmp, "/mnt/x/sub").fs
    set tmp to SimVfs.vfs_write_file(tmp, "/mnt/x/sub/new.txt", "new").fs
    set tmp to SimVfs.vfs_write_file(tmp, "/mnt/x/keep.txt", "keep").fs
    set replacement to SimVfs.resolve_mount(tmp, "/mnt/x").fs
    set rem to SimVfs.vfs_mount(vfs, "/mnt/a", replacement)
    expect rem.ok to be yes
    set vfs to rem.fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/keep.txt").data to be "keep"
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/sub/new.txt").data to be "new"
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/sub/old.txt").ok to be no
    set cur to SimVfs.resolve_mount(vfs, "/mnt/a").fs
    expect length(cur.mounts) to be 1
    expect cur.mounts[0].path to be "/sub"
end

test "tmpfs-vfs: mountpoints enforce writability for existing directories"
    import SimVfs
    set host to SimVfs.tmpfs_new()
    set host to SimVfs.fs_mkdir(host, "/locked").fs
    set host to SimVfs.fs_write_file(host, "/locked/file.txt", "hi", 420).fs
    set hr to host.root
    set hkids to hr.children
    set hlocked to hkids[0]
    set hlocked.mode to 365
    set hkids to SimVfs.list_set(hkids, 0, hlocked)
    set hr.children to hkids
    set host.root to hr
    set vfs to SimVfs.vfs_new()
    set hm to SimVfs.vfs_mount(vfs, "/mnt/host", host)
    expect hm.ok to be yes
    set vfs to hm.fs
    set deny to SimVfs.tmpfs_mount(vfs, "/mnt/host/locked")
    expect deny.ok to be no
    expect deny.reason to be "not_writable"
    set deny2 to SimVfs.tmpfs_mount(vfs, "/mnt/host/locked/sub")
    expect deny2.ok to be no
    expect deny2.reason to be "not_writable"
    expect SimVfs.vfs_read_file(deny.fs, "/mnt/host/locked/file.txt").data to be "hi"
    expect SimVfs.vfs_lookup(deny2.fs, "/mnt/host/locked/sub").ok to be no
end


test "tmpfs-vfs: Unicode format zero-width tag controls and NFC NFD spoofing are rejected"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.normalize_path(bytes_text([47, 97, 194, 173])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 139])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 140])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 141])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 142])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 143])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 225, 160, 142])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 129, 160])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 129, 165])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 187, 191])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 191, 185])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 243, 160, 128, 129])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 243, 160, 129, 191])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 243, 160, 132, 128])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 204, 129])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 225, 170, 176])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 225, 183, 128])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 131, 144])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 184, 160])) to be ""
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 226, 128, 139]), "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 239, 187, 191]), "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 194, 173]), "x", 420).reason to be "bad_path"
    set nfc to bytes_text([47, 99, 97, 102, 195, 169])
    set nfd to bytes_text([47, 99, 97, 102, 101, 204, 129])
    set nfc_wr to SimVfs.fs_write_file(fs, nfc, "ok", 420)
    expect nfc_wr.ok to be yes
    set fs to nfc_wr.fs
    expect SimVfs.fs_read_file(fs, nfc).data to be "ok"
    expect SimVfs.fs_write_file(fs, nfd, "spoof", 420).reason to be "bad_path"
    expect SimVfs.fs_lookup(fs, nfd).reason to be "bad_path"
    set listed to SimVfs.fs_list(fs, "/")
    expect listed.ok to be yes
    expect length(listed.entries) to be 1
    expect length(bytes_from_text(listed.entries[0])) to be 5
end

test "tmpfs-vfs: mount updates fail explicitly and preserve the original VFS"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    set missing to SimVfs.vfs_update_mount_fs(vfs, "/mnt/missing", SimVfs.tmpfs_new())
    expect missing.ok to be no
    expect missing.reason to be "not_found"
    expect SimVfs.vfs_lookup(missing.fs, "/mnt/a").ok to be yes
    set bad_new to SimVfs.vfs_update_mount_fs(vfs, "/mnt/a", nothing)
    expect bad_new.ok to be no
    expect bad_new.reason to be "bad_fs"
    set bad_path to SimVfs.vfs_update_mount_fs(vfs, "/mnt/a/../b", SimVfs.tmpfs_new())
    expect bad_path.ok to be no
    expect bad_path.reason to be "bad_path"
    set broken to SimVfs.tmpfs_new()
    set broken.max_bytes to 0
    set bad_fs to SimVfs.vfs_update_mount_fs(vfs, "/mnt/a", broken)
    expect bad_fs.ok to be no
    expect bad_fs.reason to be "bad_fs"
    set replacement to SimVfs.tmpfs_new()
    set replacement to SimVfs.fs_write_file(replacement, "/r.txt", "r", 420).fs
    set ok_upd to SimVfs.vfs_update_mount_fs(vfs, "/mnt/a", replacement)
    expect ok_upd.ok to be yes
    expect SimVfs.vfs_read_file(ok_upd.fs, "/mnt/a/r.txt").data to be "r"
end

test "tmpfs-vfs: extent fragmentation and inode limits enforce tightened bounds"
    import SimVfs
    expect SimVfs.tmpfs_new_with(1073741824, 1025) is nothing to be yes
    set max_limit to SimVfs.tmpfs_new_with(1073741824, 1024)
    expect max_limit.max_inodes to be 1024
    set e256 to SimVfs.tmpfs_new_with(1073741824, 8)
    set e256 to SimVfs.fs_write_file(e256, "/e", "a", 420).fs
    set er to e256.root
    set ek to er.children
    set ei to ek[0]
    set eblocks to []
    set ecount to 0
    while ecount < 256
        set eblocks to push(eblocks, {start: ecount * 2, data: "a"})
        set ecount to ecount + 1
    end
    set ei.blocks to eblocks
    set ei.size to 512
    set ek to SimVfs.list_set(ek, 0, ei)
    set er.children to ek
    set e256.root to er
    set e256.bytes_used to 512
    set e256.bytes_peak to 512
    expect SimVfs.fs_lookup(e256, "/e").ok to be yes
    set e257 to SimVfs.tmpfs_new_with(1073741824, 8)
    set e257 to SimVfs.fs_write_file(e257, "/e", "a", 420).fs
    set e2r to e257.root
    set e2k to e2r.children
    set e2i to e2k[0]
    set e2blocks to []
    set e2count to 0
    while e2count < 257
        set e2blocks to push(e2blocks, {start: e2count * 2, data: "a"})
        set e2count to e2count + 1
    end
    set e2i.blocks to e2blocks
    set e2i.size to 513
    set e2k to SimVfs.list_set(e2k, 0, e2i)
    set e2r.children to e2k
    set e257.root to e2r
    set e257.bytes_used to 513
    set e257.bytes_peak to 513
    expect SimVfs.fs_lookup(e257, "/e").reason to be "bad_fs"
end

test "tmpfs-vfs: Unicode policy rejects controls and canonical equivalents while allowing scripts symbols emoji and backslash"
    import SimVfs
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 184, 143])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 184, 128])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 184, 160])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 184, 175])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 184, 191])) to be bytes_text([47, 97, 239, 184, 191])
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 142])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 128, 174])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 129, 166])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 129, 169])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 208, 176])) to be bytes_text([47, 97, 208, 176])
    expect SimVfs.normalize_path(bytes_text([47, 97, 207, 191])) to be bytes_text([47, 97, 207, 191])
    expect SimVfs.normalize_path(bytes_text([47, 97, 239, 189, 129])) to be bytes_text([47, 97, 239, 189, 129])
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 132, 170])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 240, 157, 144, 128])) to be bytes_text([47, 97, 240, 157, 144, 128])
    expect SimVfs.normalize_path(bytes_text([47, 97, 196, 177])) to be bytes_text([47, 97, 196, 177])
    expect SimVfs.normalize_path(bytes_text([47, 99, 97, 102, 101, 204, 129])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 65, 204, 138])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 225, 132, 128, 225, 133, 161])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 234, 165, 160])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 237, 158, 176])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 234, 176, 128])) to be bytes_text([47, 234, 176, 128])
    expect SimVfs.normalize_path(bytes_text([47, 207, 177])) to be bytes_text([47, 207, 177])
    expect SimVfs.normalize_path(bytes_text([47, 208, 176])) to be bytes_text([47, 208, 176])
    expect SimVfs.normalize_path(bytes_text([47, 216, 168])) to be bytes_text([47, 216, 168])
    expect SimVfs.normalize_path(bytes_text([47, 224, 164, 149])) to be bytes_text([47, 224, 164, 149])
    expect SimVfs.normalize_path(bytes_text([47, 226, 130, 172])) to be bytes_text([47, 226, 130, 172])
    expect SimVfs.normalize_path(bytes_text([47, 240, 159, 152, 128])) to be bytes_text([47, 240, 159, 152, 128])
    expect SimVfs.normalize_path(bytes_text([47, 97, 92, 98])) to be bytes_text([47, 97, 92, 98])
    expect SimVfs.normalize_path(bytes_text([47, 99, 97, 102, 195, 169])) to be bytes_text([47, 99, 97, 102, 195, 169])
    expect SimVfs.normalize_path(bytes_text([47, 195, 133])) to be bytes_text([47, 195, 133])
    expect SimVfs.normalize_path(bytes_text([47, 228, 184, 173])) to be bytes_text([47, 228, 184, 173])
    expect SimVfs.normalize_path(bytes_text([47, 234, 176, 128])) to be bytes_text([47, 234, 176, 128])
    set fs to SimVfs.tmpfs_new()
    set wr1 to SimVfs.fs_write_file(fs, bytes_text([47, 228, 184, 173]), "z", 420)
    expect wr1.ok to be yes
    set fs to wr1.fs
    expect SimVfs.fs_read_file(fs, bytes_text([47, 228, 184, 173])).data to be "z"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 99, 97, 102, 101, 204, 129]), "spoof", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 239, 184, 143]), "spoof", 420).reason to be "bad_path"
    set cyr to SimVfs.fs_write_file(fs, bytes_text([47, 208, 176]), "cyr", 420)
    expect cyr.ok to be yes
    set fs to cyr.fs
    expect SimVfs.fs_read_file(fs, bytes_text([47, 208, 176])).data to be "cyr"
    set greek to SimVfs.fs_write_file(fs, bytes_text([47, 207, 177]), "grk", 420)
    expect greek.ok to be yes
    set fs to greek.fs
    set arabic to SimVfs.fs_write_file(fs, bytes_text([47, 216, 168]), "arb", 420)
    expect arabic.ok to be yes
    set fs to arabic.fs
    set indic to SimVfs.fs_write_file(fs, bytes_text([47, 224, 164, 149]), "dev", 420)
    expect indic.ok to be yes
    set fs to indic.fs
    set sym to SimVfs.fs_write_file(fs, bytes_text([47, 226, 130, 172]), "eur", 420)
    expect sym.ok to be yes
    set fs to sym.fs
    set emoji to SimVfs.fs_write_file(fs, bytes_text([47, 240, 159, 152, 128]), "joy", 420)
    expect emoji.ok to be yes
    set fs to emoji.fs
    set bslash to SimVfs.fs_write_file(fs, bytes_text([47, 97, 92, 98]), "bs", 420)
    expect bslash.ok to be yes
    set fs to bslash.fs
    expect SimVfs.fs_read_file(fs, bytes_text([47, 97, 92, 98])).data to be "bs"
    expect SimVfs.fs_valid(fs) to be yes
end

test "tmpfs-vfs: generated Unicode policy rejects unlisted format controls and new combining marks"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set rejected_cps to [
        1536, 1537, 1538, 1539, 1540, 1541,
        1757, 1807, 2274,
        78896, 78901, 78911,
        113824, 113825, 113827,
        70459, 125252
    ]
    set i to 0
    while i < length(rejected_cps)
        expect SimVfs.path_codepoint_allowed(rejected_cps[i]) to be no
        set i to i + 1
    end
    set rejected_paths to [
        bytes_text([47, 97, 216, 128]),
        bytes_text([47, 97, 216, 133]),
        bytes_text([47, 97, 219, 157]),
        bytes_text([47, 97, 220, 143]),
        bytes_text([47, 97, 224, 163, 162]),
        bytes_text([47, 97, 240, 147, 144, 176]),
        bytes_text([47, 97, 240, 147, 144, 191]),
        bytes_text([47, 97, 240, 155, 178, 160]),
        bytes_text([47, 97, 240, 155, 178, 163]),
        bytes_text([47, 97, 240, 145, 140, 187]),
        bytes_text([47, 97, 240, 158, 165, 132])
    ]
    set i to 0
    while i < length(rejected_paths)
        set p to rejected_paths[i]
        expect SimVfs.path_bytes_valid(p) to be no
        expect SimVfs.normalize_path(p) to be ""
        expect SimVfs.fs_write_file(fs, p, "x", 420).reason to be "bad_path"
        set i to i + 1
    end
    set allowed_cps to [233, 229, 75, 44032, 945, 1040, 1577, 2325, 8364, 128512, 92]
    set i to 0
    while i < length(allowed_cps)
        expect SimVfs.path_codepoint_allowed(allowed_cps[i]) to be yes
        set i to i + 1
    end
    set allowed_paths to [
        bytes_text([47, 99, 97, 102, 195, 169]),
        bytes_text([47, 195, 165]),
        bytes_text([47, 75]),
        bytes_text([47, 234, 176, 128]),
        bytes_text([47, 207, 177]),
        bytes_text([47, 208, 144]),
        bytes_text([47, 216, 185]),
        bytes_text([47, 224, 164, 149]),
        bytes_text([47, 226, 130, 172]),
        bytes_text([47, 240, 159, 152, 128]),
        bytes_text([47, 97, 92, 98])
    ]
    set i to 0
    while i < length(allowed_paths)
        expect SimVfs.normalize_path(allowed_paths[i]) to be allowed_paths[i]
        set i to i + 1
    end
end

test "tmpfs-vfs: deep and malformed clone inputs fail softly without dereferencing nothing"
    import SimVfs
    expect SimVfs.inode_clone(nothing) is nothing to be yes
    expect SimVfs.inode_clone({children: [], blocks: []}) is nothing to be yes
    expect SimVfs.inode_clone({children: "bad", blocks: []}) is nothing to be yes
    expect SimVfs.inode_clone({children: [], blocks: "bad"}) is nothing to be yes
    expect SimVfs.mount_clone_depth(nothing, 0) is nothing to be yes
    expect SimVfs.mount_clone_depth({path: "/m", fs: SimVfs.tmpfs_new()}, 99) is nothing to be yes
    expect SimVfs.fs_clone(nothing) is nothing to be yes
    set leaf to {id: 33, kind: "dir", name: "d33", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set chain to leaf
    set depth_i to 33
    while depth_i > 0
        set chain_parent to {id: depth_i, kind: "dir", name: "d", mode: 493, size: 0, data: "", blocks: [], children: [chain], target: "", dev_expose: no, owner_id: 0}
        set chain to chain_parent
        set depth_i to depth_i - 1
    end
    expect SimVfs.inode_clone(chain) is nothing to be yes
    set shallow to {id: 1, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(shallow) is nothing to be no
    set bad_children to SimVfs.tmpfs_new()
    set bcr to bad_children.root
    set bcr.children to "bad"
    set bad_children.root to bcr
    expect SimVfs.fs_clone(bad_children) is nothing to be yes
    expect SimVfs.fs_lookup(bad_children, "/").reason to be "bad_fs"
    set bad_blocks to SimVfs.tmpfs_new()
    set bbw to SimVfs.fs_write_file(bad_blocks, "/a", "x", 420)
    set bad_blocks to bbw.fs
    set bbr to bad_blocks.root
    set bbk to bbr.children
    set bbi to bbk[0]
    set bbi.blocks to [7]
    set bbk to SimVfs.list_set(bbk, 0, bbi)
    set bbr.children to bbk
    set bad_blocks.root to bbr
    expect SimVfs.fs_clone(bad_blocks) is nothing to be yes
    expect SimVfs.fs_read_file(bad_blocks, "/a").reason to be "bad_fs"
    set bad_fds to SimVfs.tmpfs_new()
    set bfd to bad_fds.fds
    set bfd.slots to "bad"
    set bad_fds.fds to bfd
    expect SimVfs.fs_clone(bad_fds) is nothing to be yes
    expect SimVfs.fs_open(bad_fds, "/a", 0).reason to be "bad_fs"
    set bad_slot to SimVfs.tmpfs_new()
    set bst to bad_slot.fds
    set bss to bst.slots
    set bss to SimVfs.list_set(bss, 0, 7)
    set bst.slots to bss
    set bad_slot.fds to bst
    expect SimVfs.fs_clone(bad_slot) is nothing to be yes
    set deep_fs to SimVfs.tmpfs_new()
    set mount_i to 0
    while mount_i < 9
        set parent_fs to SimVfs.tmpfs_new()
        set parent_fs.mounts to [{path: "/mnt/m", fs: deep_fs}]
        set deep_fs to parent_fs
        set mount_i to mount_i + 1
    end
    expect SimVfs.fs_clone(deep_fs) is nothing to be yes
    set deep_mount to {path: "/mnt/m", fs: deep_fs}
    expect SimVfs.mount_clone_depth(deep_mount, 0) is nothing to be yes
    expect SimVfs.mount_clone_depth({path: 7, fs: SimVfs.tmpfs_new()}, 0) is nothing to be yes
    expect SimVfs.fd_table_clone({limit: 1, slots: "bad", open_count: 0}) is nothing to be yes
    expect SimVfs.fd_update_entry({limit: 1, slots: "bad", open_count: 0}, 0, nothing) is nothing to be yes
    expect SimVfs.fd_update_inode_group({limit: 1, slots: "bad", open_count: 0}, 1, 1, shallow) is nothing to be yes
    expect SimVfs.fd_entry_make(0, "/x", 0, 0, {children: "bad", blocks: []}, 1, "", no, "/x") is nothing to be yes
    expect SimVfs.fd_entry_make(0, "/x", 0, 0, nothing, 1, "", no, "/x") is nothing to be yes
end

test "tmpfs-vfs: byte helpers validate types whole numbers and materialization bounds"
    import SimVfs
    expect length(SimVfs.byte_slice(nothing, 0, 1)) to be 0
    expect length(SimVfs.byte_slice("abc", 0, 1)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], nothing, 1)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 0, nothing)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 1.5, 1)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 0, 1.5)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], -1, 1)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 0, -1)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 0, 0)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 0, 9007199254740992)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 9007199254740992, 1)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 5, 1)) to be 0
    expect length(SimVfs.byte_slice([1, 300], 0, 2)) to be 0
    expect length(SimVfs.byte_slice([1, "x"], 0, 2)) to be 0
    set bs to SimVfs.byte_slice([1, 2, 3, 4], 1, 2)
    expect length(bs) to be 2
    expect bs[0] to be 2
    expect bs[1] to be 3
    expect length(SimVfs.byte_slice([1, 2, 3], 0, 1048577)) to be 0
    expect length(SimVfs.zero_bytes(nothing)) to be 0
    expect length(SimVfs.zero_bytes(1.5)) to be 0
    expect length(SimVfs.zero_bytes(-1)) to be 0
    expect length(SimVfs.zero_bytes(9007199254740992)) to be 0
    expect length(SimVfs.zero_bytes(1048577)) to be 0
    set zb to SimVfs.zero_bytes(4)
    expect length(zb) to be 4
    expect zb[0] to be 0
    expect zb[3] to be 0
    expect length(SimVfs.bytes_splice(nothing, 0, [1])) to be 0
    expect length(SimVfs.bytes_splice([1], 0, nothing)) to be 0
    expect length(SimVfs.bytes_splice([1], nothing, [2])) to be 0
    expect length(SimVfs.bytes_splice([1], 1.5, [2])) to be 0
    expect length(SimVfs.bytes_splice([1], -1, [2])) to be 0
    expect length(SimVfs.bytes_splice([1], 1048577, [2])) to be 0
    expect length(SimVfs.bytes_splice([1, 300], 0, [2])) to be 0
    expect length(SimVfs.bytes_splice([1], 0, [256])) to be 0
    expect length(SimVfs.bytes_splice([1, 2], 3, [9])) to be 4
    expect length(SimVfs.bytes_splice([1, 2], 1048576, [9])) to be 0
    set sp to SimVfs.bytes_splice([1, 2], 4, [9])
    expect length(sp) to be 5
    expect sp[0] to be 1
    expect sp[1] to be 2
    expect sp[2] to be 0
    expect sp[3] to be 0
    expect sp[4] to be 9
end

test "tmpfs-vfs: exported tmpfs limits enforce exact boundaries"
    import SimVfs
    expect SimVfs.tmpfs_default_max_bytes() to be 1048576
    expect SimVfs.tmpfs_default_max_inodes() to be 256
    expect SimVfs.tmpfs_max_bytes_limit() to be 1073741824
    expect SimVfs.tmpfs_max_inodes_limit() to be 1024
    expect SimVfs.tmpfs_max_io_bytes() to be 65536
    expect SimVfs.tmpfs_validate_max_blocks() to be 263168
    expect SimVfs.tmpfs_validate_max_depth() to be 128
    expect SimVfs.tmpfs_validate_max_radix() to be 525312
    expect SimVfs.tmpfs_max_copy_fs() to be 128
    set fs to SimVfs.tmpfs_new()
    expect fs.max_bytes to be 1048576
    expect fs.max_inodes to be 256
    expect SimVfs.tmpfs_new_with(0, 1) is nothing to be yes
    expect SimVfs.tmpfs_new_with(1, 0) is nothing to be yes
    expect SimVfs.tmpfs_new_with(1, 1).max_bytes to be 1
    expect SimVfs.tmpfs_new_with(1, 1).max_inodes to be 1
    expect SimVfs.tmpfs_new_with(1073741823, 1024).max_bytes to be 1073741823
    expect SimVfs.tmpfs_new_with(1073741824, 1024).max_bytes to be 1073741824
    expect SimVfs.tmpfs_new_with(1073741825, 1024) is nothing to be yes
    expect SimVfs.tmpfs_new_with(1073741824, 1023).max_inodes to be 1023
    expect SimVfs.tmpfs_new_with(1073741824, 1024).max_inodes to be 1024
    expect SimVfs.tmpfs_new_with(1073741824, 1025) is nothing to be yes
    set vlow to SimVfs.tmpfs_validate_limits(0, 0, 0)
    expect vlow.ok to be yes
    set vat to SimVfs.tmpfs_validate_limits(263168, 128, 525312)
    expect vat.ok to be yes
    expect SimVfs.tmpfs_validate_limits(263169, 128, 525312).reason to be "too_many_blocks"
    expect SimVfs.tmpfs_validate_limits(263168, 129, 525312).reason to be "too_deep"
    expect SimVfs.tmpfs_validate_limits(263168, 128, 525313).reason to be "too_many_radix"
    expect SimVfs.tmpfs_validate_limits(-1, 0, 0).ok to be no
    expect SimVfs.tmpfs_validate_limits(0, -1, 0).ok to be no
    expect SimVfs.tmpfs_validate_limits(0, 0, -1).ok to be no
    set big to "a"
    set bi to 0
    while bi < 16
        set big to big + big
        set bi to bi + 1
    end
    expect length(big) to be 65536
    set over to big + "b"
    expect length(over) to be 65537
    set fsf to SimVfs.tmpfs_new_with(131072, 8)
    set fsf to SimVfs.fs_write_file(fsf, "/f.bin", "", 420).fs
    set opf to SimVfs.fs_open(fsf, "/f.bin", 2)
    expect opf.ok to be yes
    set fsf to opf.fs
    expect SimVfs.fs_write_fd(fsf, opf.fd, big).ok to be yes
    set fsf to SimVfs.fs_write_fd(fsf, opf.fd, big).fs
    set fsf to SimVfs.fs_seek(fsf, opf.fd, 0).fs
    expect SimVfs.fs_write_fd(fsf, opf.fd, over).reason to be "too_large"
end

test "tmpfs-vfs: byte_slice rejects over-materialization counts explicitly"
    import SimVfs
    expect length(SimVfs.byte_slice([1, 2, 3], 0, 1048576)) to be 3
    expect length(SimVfs.byte_slice([1, 2, 3], 0, 1048577)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 0, 9007199254740992)) to be 0
end

test "tmpfs-vfs: single-user owner policy distinguishes owner group and other permission bits"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/owner.txt", "mine", 384).fs
    expect SimVfs.fs_read_file(fs, "/owner.txt").ok to be yes
    expect SimVfs.fs_read_file(fs, "/owner.txt").data to be "mine"
    set ow to SimVfs.fs_open(fs, "/owner.txt", 2)
    expect ow.ok to be yes
    set fs to ow.fs
    set owr to SimVfs.fs_write_fd(fs, ow.fd, "X")
    expect owr.ok to be yes
    set fs to SimVfs.fs_close(owr.fs, ow.fd).fs
    expect SimVfs.fs_read_file(fs, "/owner.txt").data to be "Xine"
    set fs to SimVfs.fs_write_file(fs, "/owner.txt", "ok", 420).fs
    expect SimVfs.fs_stat(fs, "/owner.txt").mode to be 420
    expect SimVfs.fs_read_file(fs, "/owner.txt").data to be "ok"
    set fs to SimVfs.fs_write_file(fs, "/group_r.txt", "grp", 32).fs
    expect SimVfs.fs_read_file(fs, "/group_r.txt").reason to be "not_readable"
    expect SimVfs.fs_open(fs, "/group_r.txt", 0).reason to be "not_readable"
    expect SimVfs.fs_write_file(fs, "/group_r.txt", "no", 420).reason to be "not_writable"
    set fs to SimVfs.fs_write_file(fs, "/other_r.txt", "oth", 4).fs
    expect SimVfs.fs_read_file(fs, "/other_r.txt").reason to be "not_readable"
    expect SimVfs.fs_open(fs, "/other_r.txt", 0).reason to be "not_readable"
    set fs to SimVfs.fs_write_file(fs, "/group_w.txt", "g", 16).fs
    expect SimVfs.fs_read_file(fs, "/group_w.txt").reason to be "not_readable"
    expect SimVfs.fs_write_file(fs, "/group_w.txt", "x", 420).reason to be "not_writable"
    set fs to SimVfs.fs_write_file(fs, "/other_w.txt", "o", 2).fs
    expect SimVfs.fs_read_file(fs, "/other_w.txt").reason to be "not_readable"
    expect SimVfs.fs_write_file(fs, "/other_w.txt", "x", 420).reason to be "not_writable"
    set fs to SimVfs.fs_write_file(fs, "/owner_rw.txt", "rw", 384).fs
    set rwopen to SimVfs.fs_open(fs, "/owner_rw.txt", 2)
    set fs to rwopen.fs
    set fs to SimVfs.fs_close(fs, rwopen.fd).fs
    set fs to SimVfs.fs_mkdir(fs, "/groupdir").fs
    set fs to SimVfs.fs_write_file(fs, "/groupdir/inside", "i", 384).fs
    set gr to fs.root
    set gk to gr.children
    set gi to 0
    set gout to []
    while gi < length(gk)
        set gc to gk[gi]
        if gc.name is "groupdir" then
            set gc.mode to 8
        end
        set gout to push(gout, gc)
        set gi to gi + 1
    end
    set gr.children to gout
    set fs.root to gr
    expect SimVfs.fs_lookup(fs, "/groupdir/inside").reason to be "not_searchable"
    expect SimVfs.fs_list(fs, "/groupdir").reason to be "not_readable"
    expect SimVfs.fs_read_file(fs, "/groupdir/inside").reason to be "not_searchable"
    expect SimVfs.fs_write_file(fs, "/groupdir/new", "x", 420).reason to be "not_searchable"
    set gr2 to fs.root
    set gk2 to gr2.children
    set gi2 to 0
    set gout2 to []
    while gi2 < length(gk2)
        set gc2 to gk2[gi2]
        if gc2.name is "groupdir" then
            set gc2.mode to 448
        end
        set gout2 to push(gout2, gc2)
        set gi2 to gi2 + 1
    end
    set gr2.children to gout2
    set fs.root to gr2
    expect SimVfs.fs_lookup(fs, "/groupdir/inside").ok to be yes
    expect SimVfs.fs_list(fs, "/groupdir").ok to be yes
    expect SimVfs.fs_read_file(fs, "/groupdir/inside").data to be "i"
end

test "tmpfs-vfs: clone amplification cycles oversized lists and failed ops preserve accounting"
    import SimVfs
    set shallow to {id: 1, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set cycle to shallow
    set cyc_i to 0
    while cyc_i < 40
        set cycle_parent to {id: cyc_i + 2, kind: "dir", name: "c", mode: 493, size: 0, data: "", blocks: [], children: [cycle], target: "", dev_expose: no, owner_id: 0}
        set cycle to cycle_parent
        set cyc_i to cyc_i + 1
    end
    expect SimVfs.inode_clone(cycle) is nothing to be yes
    set dup to shallow
    set dup_i to 0
    while dup_i < 12
        set dup_parent to {id: dup_i + 2, kind: "dir", name: "d", mode: 493, size: 0, data: "", blocks: [], children: [dup, dup], target: "", dev_expose: no, owner_id: 0}
        set dup to dup_parent
        set dup_i to dup_i + 1
    end
    expect SimVfs.inode_clone(dup) is nothing to be yes
    set big_blocks to []
    set bb_i to 0
    while bb_i < 257
        set big_blocks to push(big_blocks, {start: bb_i, data: "a"})
        set bb_i to bb_i + 1
    end
    set bad_block_inode to {id: 3, kind: "file", name: "f", mode: 420, size: 257, data: "", blocks: big_blocks, children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(bad_block_inode) is nothing to be yes
    set big_children to []
    set bc_i to 0
    while bc_i < 1025
        set big_children to push(big_children, shallow)
        set bc_i to bc_i + 1
    end
    set bad_child_inode to {id: 4, kind: "dir", name: "d", mode: 493, size: 0, data: "", blocks: [], children: big_children, target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(bad_child_inode) is nothing to be yes
    set fs to SimVfs.tmpfs_new_with(64, 8)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set base_bytes to fs.bytes_used
    set base_inodes to fs.inodes_used
    set base_peak to fs.bytes_peak
    set base_next to fs.next_inode
    set bad_root to fs.root
    set bad_kids to bad_root.children
    set bad_id to bad_root.id + 100
    set cyc_node to {id: bad_id, kind: "dir", name: "cyc", mode: 493, size: 0, data: "", blocks: [7], children: [], target: "", dev_expose: no, owner_id: 0}
    set cyc_kids to cyc_node.children
    set cyc_kids to push(cyc_kids, cyc_node)
    set cyc_node.children to cyc_kids
    set bad_kids to push(bad_kids, cyc_node)
    set bad_root.children to bad_kids
    set bad_fs to fs
    set bad_fs.root to bad_root
    expect SimVfs.fs_write_file(bad_fs, "/b.txt", "x", 420).reason to be "bad_fs"
    expect SimVfs.fs_mkdir(bad_fs, "/d").reason to be "bad_fs"
    expect SimVfs.fs_unlink(bad_fs, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_open(bad_fs, "/a.txt", 0).reason to be "bad_fs"
    expect SimVfs.tmpfs_usage(bad_fs).reason to be "bad_fs"
    set bad_clone to SimVfs.fs_clone(bad_fs)
    expect bad_clone is nothing to be yes
    set bad_kids2 to fs.root.children
    set big_kids to []
    set bk_i to 0
    while bk_i < 1025
        set big_kids to push(big_kids, shallow)
        set bk_i to bk_i + 1
    end
    set huge_root to fs.root
    set huge_root.children to big_kids
    set huge_fs to fs
    set huge_fs.root to huge_root
    expect SimVfs.fs_write_file(huge_fs, "/b.txt", "x", 420).reason to be "bad_fs"
    expect SimVfs.fs_mkdir(huge_fs, "/d").reason to be "bad_fs"
    expect SimVfs.tmpfs_usage(huge_fs).reason to be "bad_fs"
    set qfs to SimVfs.tmpfs_new_with(4, 2)
    set qfs to SimVfs.fs_write_file(qfs, "/a.txt", "abc", 420).fs
    set qres to SimVfs.fs_write_file(qfs, "/a.txt", "toolong", 420)
    expect qres.ok to be no
    expect qres.reason to be "no_space"
    expect qres.fs.bytes_used to be 3
    expect qres.fs.bytes_peak to be 3
    expect qres.fs.inodes_used to be 2
    expect qres.fs.next_inode to be 3
    expect SimVfs.fs_read_file(qres.fs, "/a.txt").data to be "abc"
    set ires to SimVfs.fs_mkdir(qfs, "/newdir")
    expect ires.ok to be no
    expect ires.reason to be "no_inodes"
    expect ires.fs.bytes_used to be 3
    expect ires.fs.bytes_peak to be 3
    expect ires.fs.inodes_used to be 2
    expect ires.fs.next_inode to be 3
    expect SimVfs.fs_lookup(ires.fs, "/newdir").ok to be no
    expect fs.bytes_used to be base_bytes
    expect fs.inodes_used to be base_inodes
    expect fs.bytes_peak to be base_peak
    expect fs.next_inode to be base_next
end

test "tmpfs-vfs: detached fd writes enforce extent count without poisoning accounting"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(1073741824, 8)
    set fs to SimVfs.fs_write_file(fs, "/e", "a", 420).fs
    set er to fs.root
    set ek to er.children
    set ei to ek[0]
    set eblocks to []
    set ecount to 0
    while ecount < 256
        set eblocks to push(eblocks, {start: ecount * 3, data: "aa"})
        set ecount to ecount + 1
    end
    set ei.blocks to eblocks
    set ei.size to 768
    set ek to SimVfs.list_set(ek, 0, ei)
    set er.children to ek
    set fs.root to er
    set fs.bytes_used to 768
    set fs.bytes_peak to 768
    expect SimVfs.fs_valid(fs) to be yes
    set op to SimVfs.fs_open(fs, "/e", 2)
    expect op.ok to be yes
    set fs to op.fs
    set sk1 to SimVfs.fs_seek(fs, op.fd, 1)
    set fs to sk1.fs
    set linked_wr to SimVfs.fs_write_fd(fs, op.fd, "b")
    expect linked_wr.ok to be no
    expect linked_wr.reason to be "too_many_extents"
    expect SimVfs.fs_valid(linked_wr.fs) to be yes
    expect linked_wr.fs.bytes_used to be 768
    set fs to SimVfs.fs_unlink(linked_wr.fs, "/e").fs
    expect SimVfs.fs_valid(fs) to be yes
    expect fs.bytes_used to be 768
    expect fs.inodes_used to be 2
    set sk2 to SimVfs.fs_seek(fs, op.fd, 1)
    set fs to sk2.fs
    set detached_wr to SimVfs.fs_write_fd(fs, op.fd, "b")
    expect detached_wr.ok to be no
    expect detached_wr.reason to be "too_many_extents"
    expect SimVfs.fs_valid(detached_wr.fs) to be yes
    expect detached_wr.fs.bytes_used to be 768
    expect detached_wr.fs.inodes_used to be 2
    set sk3 to SimVfs.fs_seek(detached_wr.fs, op.fd, 0)
    set rd to SimVfs.fs_read_fd(sk3.fs, op.fd, 2)
    expect rd.ok to be yes
    expect rd.data to be "aa"
    set cl to SimVfs.fs_close(rd.fs, op.fd)
    expect cl.ok to be yes
    expect SimVfs.fs_valid(cl.fs) to be yes
    expect cl.fs.bytes_used to be 0
    expect cl.fs.inodes_used to be 1
end

test "tmpfs-vfs: oversized extent splits and slices fail within bounded materialization"
    import SimVfs
    set big to "a"
    set big_i to 0
    while big_i < 21
        set big to big + big
        set big_i to big_i + 1
    end
    set big to big + "a"
    expect length(bytes_from_text(big)) to be 2097153
    set fs to SimVfs.tmpfs_new_with(1073741824, 8)
    set wrfile to SimVfs.fs_write_file(fs, "/big.bin", big, 420)
    expect wrfile.ok to be no
    expect wrfile.reason to be "too_large"
    expect wrfile.fs.bytes_used to be 0
    expect wrfile.fs.inodes_used to be 1
    expect wrfile.fs.next_inode to be 2
    expect SimVfs.fs_valid(wrfile.fs) to be yes
    set fs to SimVfs.fs_write_file(fs, "/small.bin", "abc", 420).fs
    set badr to fs.root
    set badk to badr.children
    set badi to badk[0]
    set badi.blocks to [{start: 0, data: big}]
    set badi.size to 2097153
    set badk to SimVfs.list_set(badk, 0, badi)
    set badr.children to badk
    set fs.root to badr
    set fs.bytes_used to 2097153
    set fs.bytes_peak to 2097153
    expect SimVfs.fs_valid(fs) to be no
    expect SimVfs.fs_read_file(fs, "/small.bin").reason to be "bad_fs"
    expect SimVfs.fs_open(fs, "/small.bin", 0).reason to be "bad_fs"
    set direct to SimVfs.blocks_write([{start: 0, data: big}], 10, bytes_from_text("x"))
    expect direct is nothing to be yes
    expect SimVfs.str_slice(big, 0, 1) to be ""
    expect SimVfs.starts_with(big, "a") to be no
    set huge_path to "/" + big
    expect SimVfs.normalize_path(huge_path) to be ""
    expect length(SimVfs.path_parts(huge_path)) to be 0
    expect SimVfs.path_parent(huge_path) to be ""
    expect SimVfs.path_basename(huge_path) to be ""
    expect SimVfs.path_join("/a", big) to be ""
end

test "tmpfs-vfs: binary payload byte lengths and quotas remain exact across multibyte data"
    import SimVfs
    set payload to bytes_text([0, 1, 127, 195, 169, 240, 159, 152, 128, 10, 13])
    expect length(bytes_from_text(payload)) to be 11
    set fs to SimVfs.tmpfs_new_with(11, 8)
    set wr to SimVfs.fs_write_file(fs, "/b.bin", payload, 420)
    expect wr.ok to be yes
    set fs to wr.fs
    expect SimVfs.fs_valid(fs) to be yes
    expect fs.bytes_used to be 11
    expect SimVfs.fs_stat(fs, "/b.bin").size to be 11
    set rd to SimVfs.fs_read_file(fs, "/b.bin")
    expect rd.ok to be yes
    expect rd.data to be payload
    expect length(bytes_from_text(rd.data)) to be 11
    set over to SimVfs.fs_write_file(fs, "/c.bin", "x", 420)
    expect over.ok to be no
    expect over.reason to be "no_space"
    expect SimVfs.fs_valid(over.fs) to be yes
    expect over.fs.bytes_used to be 11
    expect SimVfs.fs_read_file(over.fs, "/b.bin").data to be payload
    set shrink to SimVfs.fs_write_file(fs, "/b.bin", bytes_text([0, 1]), 420)
    expect shrink.ok to be yes
    set fs to shrink.fs
    expect SimVfs.fs_valid(fs) to be yes
    expect fs.bytes_used to be 2
    expect SimVfs.fs_stat(fs, "/b.bin").size to be 2
    expect SimVfs.fs_read_file(fs, "/b.bin").data to be bytes_text([0, 1])
    expect SimVfs.str_slice(payload, 0, 3) to be bytes_text([0, 1, 127])
end

test "tmpfs-vfs: bounded UTF-8 byte counting rejects oversized multibyte text before materialization"
    import SimVfs
    set wide to "😀"
    set wide_i to 0
    while wide_i < 19
        set wide to wide + wide
        set wide_i to wide_i + 1
    end
    set wide to wide + "😀"
    expect length(wide) to be 524289
    expect SimVfs.utf8_byte_len_capped(wide, 1048576) to be 1048577
    expect SimVfs.utf8_byte_len_capped(wide, 2097152) to be 2097153
    expect SimVfs.str_slice(wide, 0, 1) to be ""
    expect SimVfs.starts_with(wide, "😀") to be no
    set edit_res to SimVfs.blocks_edit_check([{start: 0, data: wide}], 0, 1)
    expect edit_res.ok to be no
    expect edit_res.reason to be "too_large"
    set fake_inode to {id: 1, kind: "file", name: "x", mode: 420, size: 2097156, data: "", blocks: [{start: 0, data: wide}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(fake_inode, 0, 1)) to be 0
    expect SimVfs.blocks_write([{start: 0, data: wide}], 0, bytes_from_text("x")) is nothing to be yes
    set fs to SimVfs.tmpfs_new_with(1073741824, 8)
    set wr to SimVfs.fs_write_file(fs, "/wide.bin", wide, 420)
    expect wr.ok to be no
    expect wr.reason to be "too_large"
    expect SimVfs.fs_valid(wr.fs) to be yes
    expect SimVfs.str_slice("é😀a", 0, 2) to be "é"
    expect SimVfs.starts_with("é😀a", "é") to be yes
end

test "tmpfs-vfs: mount resolution failures fail closed instead of using shadowed root paths"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.vfs_mkdir_p(vfs, "/mnt/a").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/root.txt", "shadow").fs
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/root.txt").data to be "shadow"
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/a").fs
    expect SimVfs.fs_valid(vfs) to be yes
    set bad_res1 to SimVfs.resolve_mount(vfs, nothing)
    expect bad_res1.ok to be no
    expect bad_res1.mounted to be no
    expect bad_res1.reason to be "bad_path"
    set bad_res2 to SimVfs.resolve_mount(vfs, "")
    expect bad_res2.ok to be no
    expect bad_res2.mounted to be no
    expect bad_res2.reason to be "bad_path"
    set bad_vfs to vfs
    set mounts to bad_vfs.mounts
    set m0 to mounts[0]
    set m0.path to "./mnt/a"
    set mounts to SimVfs.list_set(mounts, 0, m0)
    set bad_vfs.mounts to mounts
    expect SimVfs.fs_valid(bad_vfs) to be no
    expect SimVfs.vfs_read_file(bad_vfs, "/mnt/a/root.txt").reason to be "bad_fs"
    expect SimVfs.vfs_lookup(bad_vfs, "/mnt/a/root.txt").reason to be "bad_fs"
    expect SimVfs.vfs_list(bad_vfs, "/mnt/a").reason to be "bad_fs"
    expect SimVfs.vfs_write_file(bad_vfs, "/mnt/a/new.txt", "x").reason to be "bad_fs"
    expect SimVfs.vfs_unlink(bad_vfs, "/mnt/a/root.txt").reason to be "bad_fs"
    expect SimVfs.vfs_mkdir(bad_vfs, "/mnt/a/sub").reason to be "bad_fs"
    expect SimVfs.vfs_mkdir_p(bad_vfs, "/mnt/a/sub/deep").reason to be "bad_fs"
    expect SimVfs.vfs_mkdev(bad_vfs, "/mnt/a/dev", "uart").reason to be "bad_fs"
    expect SimVfs.vfs_open(bad_vfs, "/mnt/a/root.txt", 0).reason to be "bad_fs"
    expect SimVfs.fs_mounted(bad_vfs, "/mnt/a") to be no
end

test "tmpfs-vfs: malformed graph fan-out lists are capped and fail closed"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 64, 16).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/gone.txt", "abc").fs
    set op to SimVfs.vfs_open(vfs, "/mnt/a/gone.txt", 2)
    set vfs to op.fs
    set unlinked to SimVfs.vfs_unlink(vfs, "/mnt/a/gone.txt")
    set vfs to unlinked.fs
    set rem to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 16, 8)
    set vfs to rem.fs
    set detid to vfs.detached[0].fs_id
    set bad_fds to SimVfs.fs_echo(vfs)
    set bad_fds.fds to {limit: 1, slots: "bad", open_count: 0}
    expect SimVfs.vfs_fd_references_fs_id(bad_fds, detid) to be yes
    expect length(SimVfs.vfs_prune_detached(bad_fds).detached) to be length(vfs.detached)
    set oversized_slots to SimVfs.fs_echo(vfs)
    set fake_slots to []
    set slot_i to 0
    while slot_i < 17
        set fake_slots to push(fake_slots, nothing)
        set slot_i to slot_i + 1
    end
    set ft to oversized_slots.fds
    set ft.slots to fake_slots
    set oversized_slots.fds to ft
    expect SimVfs.vfs_fd_references_fs_id(oversized_slots, detid) to be yes
    set bad_mounts to SimVfs.fs_echo(vfs)
    set fm to bad_mounts.mounts
    set fm0 to fm[0]
    set fm0.path to "./mnt/a"
    set fm to SimVfs.list_set(fm, 0, fm0)
    set bad_mounts.mounts to fm
    expect SimVfs.vfs_fd_references_fs_id(bad_mounts, detid) to be yes
    expect length(SimVfs.vfs_prune_detached(bad_mounts).detached) to be length(vfs.detached)
    set bad_detached to SimVfs.fs_echo(vfs)
    set bad_detached.detached to ["bad"]
    expect SimVfs.vfs_fd_references_fs_id(bad_detached, detid) to be yes
    expect length(SimVfs.vfs_prune_detached(bad_detached).detached) to be 1
    set detached_ok to SimVfs.vfs_prune_detached(vfs)
    expect SimVfs.fs_valid(detached_ok) to be yes
    expect length(detached_ok.detached) to be 1
end

test "tmpfs-vfs: nested detached quotas survive remounts and stale external clones cannot be mounted"
    import SimVfs
    set v to SimVfs.vfs_new()
    set v to SimVfs.tmpfs_mount_with(v, "/mnt/a", 16, 8).fs
    set v to SimVfs.vfs_write_file(v, "/mnt/a/outer.txt", "outer").fs
    set v to SimVfs.tmpfs_mount_with(v, "/mnt/a/sub", 16, 8).fs
    set v to SimVfs.vfs_write_file(v, "/mnt/a/sub/deep.txt", "deep").fs
    expect SimVfs.fs_valid(v) to be yes
    set op to SimVfs.vfs_open(v, "/mnt/a/sub/deep.txt", 2)
    expect op.ok to be yes
    set v to op.fs
    set rm to SimVfs.vfs_unlink(v, "/mnt/a/sub/deep.txt")
    expect rm.ok to be yes
    set v to rm.fs
    expect SimVfs.fs_valid(v) to be yes
    set deep1 to SimVfs.resolve_mount(v, "/mnt/a/sub").fs
    expect deep1.bytes_used to be 4
    expect deep1.inodes_used to be 2
    expect deep1.external_ref_ok to be yes
    expect SimVfs.fs_valid(deep1) to be yes
    set stale to SimVfs.resolve_mount(v, "/mnt/a/sub").fs
    set sk to SimVfs.vfs_seek(v, op.fd, 4)
    set v to sk.fs
    expect SimVfs.fs_valid(v) to be yes
    set grow to SimVfs.vfs_write_fd(v, op.fd, "-more")
    expect grow.ok to be yes
    set v to grow.fs
    expect SimVfs.fs_valid(v) to be yes
    set deep2 to SimVfs.resolve_mount(v, "/mnt/a/sub").fs
    expect deep2.bytes_used to be 9
    expect deep2.inodes_used to be 2
    expect deep2.external_ref_ok to be yes
    expect SimVfs.fs_valid(deep2) to be yes
    expect stale.bytes_used to be 4
    expect SimVfs.fs_valid(stale) to be yes
    set sk_fail to SimVfs.vfs_seek(v, op.fd, 9)
    set v to sk_fail.fs
    set fail_grow to SimVfs.vfs_write_fd(v, op.fd, "12345678")
    expect fail_grow.ok to be no
    expect fail_grow.reason to be "no_space"
    expect SimVfs.fs_valid(fail_grow.fs) to be yes
    expect SimVfs.resolve_mount(fail_grow.fs, "/mnt/a/sub").fs.bytes_used to be 9
    set v to fail_grow.fs
    set s0 to SimVfs.vfs_seek(v, op.fd, 0)
    set v to s0.fs
    set rd to SimVfs.vfs_read_fd(v, op.fd, 20)
    expect rd.ok to be yes
    expect rd.data to be "deep-more"
    set v to rd.fs
    expect SimVfs.fs_valid(v) to be yes
    set rem to SimVfs.tmpfs_mount_with(v, "/mnt/a", 32, 8)
    expect rem.ok to be yes
    set v to rem.fs
    expect SimVfs.fs_valid(v) to be yes
    set deep3 to SimVfs.resolve_mount(v, "/mnt/a/sub").fs
    expect deep3.bytes_used to be 9
    expect deep3.inodes_used to be 2
    expect deep3.external_ref_ok to be yes
    set fresh_v to SimVfs.vfs_new()
    set stale_mount to SimVfs.vfs_mount(fresh_v, "/mnt/stale", stale)
    expect stale_mount.ok to be no
    expect stale_mount.reason to be "bad_fs"
    expect SimVfs.fs_valid(stale_mount.fs) to be yes
    expect SimVfs.fs_mounted(stale_mount.fs, "/mnt/stale") to be no
    set cl to SimVfs.vfs_close(v, op.fd)
    expect cl.ok to be yes
    set v to cl.fs
    expect SimVfs.fs_valid(v) to be yes
    set deep_done to SimVfs.resolve_mount(v, "/mnt/a/sub").fs
    expect deep_done.bytes_used to be 0
    expect deep_done.inodes_used to be 1
    expect deep_done.external_ref_ok to be no
    expect SimVfs.fs_valid(deep_done) to be yes
end

test "tmpfs-vfs: fs_list is deterministically sorted and tarfs reports malformed and over-quota entries"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/c.txt", "c", 420).fs
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "a", 420).fs
    set fs to SimVfs.fs_write_file(fs, "/b.txt", "b", 420).fs
    set ls to SimVfs.fs_list(fs, "/")
    expect ls.ok to be yes
    expect ls.entries[0] to be "a.txt"
    expect ls.entries[1] to be "b.txt"
    expect ls.entries[2] to be "c.txt"
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/sorted").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/sorted/z", "z").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/sorted/m", "m").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/sorted/a", "a").fs
    set vls to SimVfs.vfs_list(vfs, "/mnt/sorted")
    expect vls.ok to be yes
    expect vls.entries[0] to be "a"
    expect vls.entries[1] to be "m"
    expect vls.entries[2] to be "z"
    set imp_bad to SimVfs.tarfs_import("ok.txt:hi\nmalformed\nother.txt:yo\n")
    expect imp_bad.ok to be no
    expect imp_bad.reason to be "malformed_line"
    expect imp_bad.fs.import_ok to be no
    expect imp_bad.fs.import_error_count to be 1
    expect imp_bad.fs.import_errors[0].line to be 2
    expect imp_bad.fs.import_errors[0].reason to be "malformed_line"
    expect SimVfs.fs_valid(imp_bad.fs) to be yes
    expect SimVfs.fs_read_file(imp_bad.fs, "/ok.txt").data to be "hi"
    expect SimVfs.fs_read_file(imp_bad.fs, "/other.txt").data to be "yo"
    set tbad to SimVfs.tarfs_new("badline")
    expect tbad.import_ok to be no
    expect tbad.import_error_count to be 1
    expect tbad.reason to be "malformed_line"
    expect SimVfs.fs_valid(tbad) to be yes
    set imp_over to SimVfs.tarfs_import_with("ok.txt:hi\nhuge.txt:12345\n", 4, 8)
    expect imp_over.ok to be no
    expect imp_over.reason to be "no_space"
    expect imp_over.fs.import_ok to be no
    expect imp_over.fs.import_error_count to be 1
    expect imp_over.fs.import_errors[0].name to be "huge.txt"
    expect imp_over.fs.import_errors[0].reason to be "no_space"
    expect imp_over.fs.bytes_used to be 2
    expect imp_over.fs.inodes_used to be 2
    expect SimVfs.fs_read_file(imp_over.fs, "/ok.txt").data to be "hi"
    expect SimVfs.fs_read_file(imp_over.fs, "/huge.txt").ok to be no
    expect SimVfs.fs_valid(imp_over.fs) to be yes
    set imp_inodes to SimVfs.tarfs_import_with("a:1\nb:2\n", 100, 2)
    expect imp_inodes.ok to be no
    expect imp_inodes.reason to be "no_inodes"
    expect imp_inodes.fs.import_error_count to be 1
    expect imp_inodes.fs.import_errors[0].line to be 2
    expect imp_inodes.fs.import_errors[0].name to be "b"
    expect imp_inodes.fs.import_errors[0].reason to be "no_inodes"
    expect imp_inodes.fs.bytes_used to be 1
    expect imp_inodes.fs.inodes_used to be 2
    expect SimVfs.fs_valid(imp_inodes.fs) to be yes
    set imp_badlim to SimVfs.tarfs_import_with("a:1", 0, 8)
    expect imp_badlim.ok to be no
    expect imp_badlim.reason to be "bad_limit"
    expect imp_badlim.fs.import_ok to be no
    expect imp_badlim.fs.import_error_count to be 1
    expect imp_badlim.fs.import_errors[0].reason to be "bad_limit"
    expect SimVfs.fs_valid(imp_badlim.fs) to be yes
end

test "tmpfs-vfs: exact multi-node accounting and both-counter corruption are rejected"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(32, 8)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abcd", 420).fs
    set fs to SimVfs.fs_write_file(fs, "/b.txt", "efghij", 420).fs
    expect SimVfs.fs_valid(fs) to be yes
    expect fs.bytes_used to be 10
    expect fs.bytes_peak to be 10
    expect fs.inodes_used to be 3
    set sum_bad to fs
    set sr to sum_bad.root
    set sk to sr.children
    set sbi to sk[1]
    set sbk to sbi.blocks
    set sb0 to sbk[0]
    set sb0.data to "efghi"
    set sbk to SimVfs.list_set(sbk, 0, sb0)
    set sbi.blocks to sbk
    set sbi.size to 5
    set sk to SimVfs.list_set(sk, 1, sbi)
    set sr.children to sk
    set sum_bad.root to sr
    expect SimVfs.fs_valid(sum_bad) to be no
    expect SimVfs.fs_read_file(sum_bad, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_write_file(sum_bad, "/c.txt", "x", 420).reason to be "bad_fs"
    expect SimVfs.fs_mkdir(sum_bad, "/d").reason to be "bad_fs"
    expect SimVfs.fs_unlink(sum_bad, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_open(sum_bad, "/a.txt", 0).reason to be "bad_fs"
    expect SimVfs.tmpfs_usage(sum_bad).reason to be "bad_fs"
    set b1 to fs
    set b1.bytes_used to 4
    set b1.bytes_peak to 4
    expect SimVfs.fs_valid(b1) to be no
    expect SimVfs.fs_read_file(b1, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_write_file(b1, "/c.txt", "x", 420).reason to be "bad_fs"
    expect SimVfs.fs_mkdir(b1, "/d").reason to be "bad_fs"
    expect SimVfs.fs_unlink(b1, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_open(b1, "/a.txt", 0).reason to be "bad_fs"
    expect SimVfs.tmpfs_usage(b1).reason to be "bad_fs"
    set b2 to fs
    set b2.bytes_used to 10
    set b2.bytes_peak to 4
    expect SimVfs.fs_valid(b2) to be no
    expect SimVfs.fs_write_file(b2, "/c.txt", "x", 420).reason to be "bad_fs"
    set b3 to fs
    set b3.bytes_used to 4
    set b3.bytes_peak to 10
    expect SimVfs.fs_valid(b3) to be no
    expect SimVfs.fs_read_file(b3, "/b.txt").reason to be "bad_fs"
    set b4 to fs
    set b4.bytes_used to 9
    set b4.bytes_peak to 10
    expect SimVfs.fs_valid(b4) to be no
    expect SimVfs.fs_valid(fs) to be yes
    expect SimVfs.fs_read_file(fs, "/b.txt").data to be "efghij"
    expect fs.bytes_used to be 10
    expect fs.bytes_peak to be 10
end

test "tmpfs-vfs: malformed device node states fail closed across operations"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(16, 8)
    set mk to SimVfs.fs_mkdev(fs, "/devd", "uart", 438)
    expect mk.ok to be yes
    set fs to mk.fs
    expect SimVfs.fs_valid(fs) to be yes
    expect fs.bytes_used to be 0
    expect fs.inodes_used to be 2
    set bad_size to fs
    set br to bad_size.root
    set bk to br.children
    set bd to bk[0]
    set bd.size to 4
    set bk to SimVfs.list_set(bk, 0, bd)
    set br.children to bk
    set bad_size.root to br
    expect SimVfs.fs_valid(bad_size) to be no
    expect SimVfs.fs_read_file(bad_size, "/devd").reason to be "bad_fs"
    expect SimVfs.fs_lookup(bad_size, "/devd").reason to be "bad_fs"
    expect SimVfs.fs_stat(bad_size, "/devd").ok to be no
    expect SimVfs.fs_unlink(bad_size, "/devd").reason to be "bad_fs"
    expect SimVfs.fs_mkdev(bad_size, "/devx", "null", 438).reason to be "bad_fs"
    expect SimVfs.tmpfs_usage(bad_size).reason to be "bad_fs"
    set vfs to SimVfs.vfs_new()
    expect SimVfs.fs_mount(vfs, "/mnt/baddev", bad_size).reason to be "bad_fs"
    set bad_target to fs
    set tr to bad_target.root
    set tk to tr.children
    set td to tk[0]
    set td.target to "bad target!"
    set tk to SimVfs.list_set(tk, 0, td)
    set tr.children to tk
    set bad_target.root to tr
    expect SimVfs.fs_valid(bad_target) to be no
    expect SimVfs.fs_read_file(bad_target, "/devd").reason to be "bad_fs"
    set bad_children to fs
    set cr to bad_children.root
    set ck to cr.children
    set cd to ck[0]
    set cd.children to [cr]
    set ck to SimVfs.list_set(ck, 0, cd)
    set cr.children to ck
    set bad_children.root to cr
    expect SimVfs.fs_valid(bad_children) to be no
    expect SimVfs.fs_lookup(bad_children, "/devd").reason to be "bad_fs"
    set bad_blocks to fs
    set blr to bad_blocks.root
    set blk to blr.children
    set bld to blk[0]
    set bld.blocks to [{start: 0, data: "x"}]
    set blk to SimVfs.list_set(blk, 0, bld)
    set blr.children to blk
    set bad_blocks.root to blr
    expect SimVfs.fs_valid(bad_blocks) to be no
    expect SimVfs.fs_mkdev(bad_blocks, "/devx", "null", 438).reason to be "bad_fs"
    set bad_acct to fs
    set bad_acct.bytes_used to 1
    set bad_acct.bytes_peak to 1
    expect SimVfs.fs_valid(bad_acct) to be no
    expect SimVfs.fs_read_file(bad_acct, "/devd").reason to be "bad_fs"
    set bad_data to fs
    set dr to bad_data.root
    set dk to dr.children
    set dd to dk[0]
    set dd.data to "x"
    set dk to SimVfs.list_set(dk, 0, dd)
    set dr.children to dk
    set bad_data.root to dr
    expect SimVfs.fs_valid(bad_data) to be no
    expect SimVfs.fs_read_file(bad_data, "/devd").reason to be "bad_fs"
    set bad_expose to fs
    set er to bad_expose.root
    set ek to er.children
    set ed to ek[0]
    set ed.dev_expose to 7
    set ek to SimVfs.list_set(ek, 0, ed)
    set er.children to ek
    set bad_expose.root to er
    expect SimVfs.fs_valid(bad_expose) to be no
    expect SimVfs.fs_read_file(bad_expose, "/devd").reason to be "bad_fs"
    expect SimVfs.fs_valid(fs) to be yes
    expect SimVfs.fs_read_file(fs, "/devd").reason to be "is_dev"
    set ub to SimVfs.fs_unlink(fs, "/devd")
    expect ub.ok to be yes
    expect SimVfs.fs_valid(ub.fs) to be yes
    expect ub.fs.bytes_used to be 0
    expect ub.fs.inodes_used to be 1
end

test "tmpfs-vfs: repeated writes and multi-mount updates remain bounded and exact"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(4096, 64)
    set fs to SimVfs.fs_write_file(fs, "/r.txt", "abcd", 420).fs
    expect fs.bytes_used to be 4
    expect fs.bytes_peak to be 4
    set i to 0
    while i < 48
        set fs to SimVfs.fs_write_file(fs, "/r.txt", "xy", 420).fs
        set i to i + 1
    end
    expect SimVfs.fs_valid(fs) to be yes
    expect fs.bytes_used to be 2
    expect fs.bytes_peak to be 4
    expect fs.inodes_used to be 2
    expect SimVfs.fs_read_file(fs, "/r.txt").data to be "xy"
    set vfs to SimVfs.vfs_new()
    set mounted to ["/mnt/a", "/mnt/b", "/mnt/c", "/mnt/d", "/mnt/e", "/mnt/f"]
    for each mp in mounted
        set mres to SimVfs.tmpfs_mount_with(vfs, mp, 256, 8)
        expect mres.ok to be yes
        set vfs to mres.fs
        set vfs to SimVfs.vfs_write_file(vfs, mp + "/f", "seed", 420).fs
    end
    expect SimVfs.fs_valid(vfs) to be yes
    set work_i to 0
    while work_i < 12
        set mi to 0
        for each mp in mounted
            set target_path to mp + "/f"
            set wres to SimVfs.vfs_write_file(vfs, target_path, "ab", 420)
            expect wres.ok to be yes
            set vfs to wres.fs
            set rres to SimVfs.vfs_read_file(vfs, target_path)
            expect rres.ok to be yes
            expect rres.data to be "ab"
            set resm to SimVfs.resolve_mount(vfs, target_path)
            expect resm.ok to be yes
            expect resm.fs.bytes_used to be 2
            expect resm.fs.bytes_peak to be 4
            expect resm.fs.inodes_used to be 2
            expect SimVfs.fs_valid(resm.fs) to be yes
            set mi to mi + 1
        end
        set work_i to work_i + 1
    end
    expect SimVfs.fs_valid(vfs) to be yes
    set mi to 0
    for each mp in mounted
        set resm to SimVfs.resolve_mount(vfs, mp + "/f")
        expect resm.ok to be yes
        expect resm.fs.bytes_used to be 2
        expect resm.fs.bytes_peak to be 4
        expect resm.fs.inodes_used to be 2
        set mi to mi + 1
    end
end

test "tmpfs-vfs: clone filesystem budget rejects over-budget trees without mutation"
    import SimVfs
    expect SimVfs.tmpfs_max_copy_fs() to be 128
    set mpaths to ["/mnt/m0", "/mnt/m1", "/mnt/m2", "/mnt/m3", "/mnt/m4", "/mnt/m5", "/mnt/m6", "/mnt/m7", "/mnt/m8", "/mnt/m9", "/mnt/m10", "/mnt/m11", "/mnt/m12", "/mnt/m13", "/mnt/m14", "/mnt/m15", "/mnt/m16", "/mnt/m17", "/mnt/m18", "/mnt/m19", "/mnt/m20", "/mnt/m21", "/mnt/m22", "/mnt/m23", "/mnt/m24", "/mnt/m25", "/mnt/m26", "/mnt/m27", "/mnt/m28", "/mnt/m29", "/mnt/m30", "/mnt/m31", "/mnt/m32", "/mnt/m33", "/mnt/m34", "/mnt/m35", "/mnt/m36", "/mnt/m37", "/mnt/m38", "/mnt/m39", "/mnt/m40", "/mnt/m41", "/mnt/m42", "/mnt/m43", "/mnt/m44", "/mnt/m45", "/mnt/m46", "/mnt/m47", "/mnt/m48", "/mnt/m49", "/mnt/m50", "/mnt/m51", "/mnt/m52", "/mnt/m53", "/mnt/m54", "/mnt/m55", "/mnt/m56", "/mnt/m57", "/mnt/m58", "/mnt/m59", "/mnt/m60", "/mnt/m61", "/mnt/m62", "/mnt/m63"]
    set cpaths to ["/mnt/c0", "/mnt/c1", "/mnt/c2", "/mnt/c3", "/mnt/c4", "/mnt/c5", "/mnt/c6", "/mnt/c7", "/mnt/c8", "/mnt/c9", "/mnt/c10", "/mnt/c11", "/mnt/c12", "/mnt/c13", "/mnt/c14", "/mnt/c15", "/mnt/c16", "/mnt/c17", "/mnt/c18", "/mnt/c19", "/mnt/c20", "/mnt/c21", "/mnt/c22", "/mnt/c23", "/mnt/c24", "/mnt/c25", "/mnt/c26", "/mnt/c27", "/mnt/c28", "/mnt/c29", "/mnt/c30", "/mnt/c31", "/mnt/c32", "/mnt/c33", "/mnt/c34", "/mnt/c35", "/mnt/c36", "/mnt/c37", "/mnt/c38", "/mnt/c39", "/mnt/c40", "/mnt/c41", "/mnt/c42", "/mnt/c43", "/mnt/c44", "/mnt/c45", "/mnt/c46", "/mnt/c47", "/mnt/c48", "/mnt/c49", "/mnt/c50", "/mnt/c51", "/mnt/c52", "/mnt/c53", "/mnt/c54", "/mnt/c55", "/mnt/c56", "/mnt/c57", "/mnt/c58", "/mnt/c59", "/mnt/c60", "/mnt/c61", "/mnt/c62", "/mnt/c63"]
    set leafs to []
    set li to 0
    while li < 127
        set lf to SimVfs.tmpfs_new()
        set lf.fs_id to 200000 + li
        set leafs to push(leafs, lf)
        set li to li + 1
    end
    set child63 to SimVfs.tmpfs_new()
    set child63.fs_id to 100001
    set ci to 0
    while ci < 64
        set child63 to SimVfs.fs_mkdir_p(child63, cpaths[ci]).fs
        set ci to ci + 1
    end
    set cm to []
    set ci to 0
    while ci < 63
        set cm to push(cm, {path: cpaths[ci], fs: leafs[ci]})
        set ci to ci + 1
    end
    set child63.mounts to cm
    set root128 to SimVfs.tmpfs_new()
    set root128.fs_id to 100000
    set ri to 0
    while ri < 64
        set root128 to SimVfs.fs_mkdir_p(root128, mpaths[ri]).fs
        set ri to ri + 1
    end
    set rm to [{path: mpaths[0], fs: child63}]
    set ri to 1
    while ri < 64
        set rm to push(rm, {path: mpaths[ri], fs: leafs[62 + ri]})
        set ri to ri + 1
    end
    set root128.mounts to rm
    set ok_clone to SimVfs.fs_clone(root128)
    expect ok_clone is nothing to be no
    set leaf136 to SimVfs.tmpfs_new()
    set leaf136.fs_id to 300000
    set cm64 to push(cm, {path: cpaths[63], fs: leaf136})
    set child63.mounts to cm64
    set rm to SimVfs.list_set(rm, 0, {path: mpaths[0], fs: child63})
    set root128.mounts to rm
    expect SimVfs.fs_clone(root128) is nothing to be yes
    expect length(root128.mounts) to be 64
    expect length(child63.mounts) to be 64
    set small_root to SimVfs.tmpfs_new()
    set small_root.fs_id to 400000
    set small_root to SimVfs.fs_mkdir_p(small_root, "/mnt/m0").fs
    set small_root.mounts to [{path: "/mnt/m0", fs: leafs[0]}]
    set small_clone to SimVfs.fs_clone(small_root)
    expect small_clone is nothing to be no
    expect length(small_clone.mounts) to be 1
    expect small_clone.mounts[0].path to be "/mnt/m0"
end

test "tmpfs-vfs: lookup APIs enforce read permission before exposing file payloads"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set wr to SimVfs.fs_write_file(fs, "/secret.bin", "leaked-payload", 0)
    expect wr.ok to be yes
    set fs to wr.fs
    set direct to SimVfs.fs_lookup(fs, "/secret.bin")
    expect direct.ok to be no
    expect direct.reason to be "not_readable"
    expect direct.inode is nothing to be yes
    expect direct.blocks is nothing to be yes
    set readable to SimVfs.fs_write_file(fs, "/public.bin", "visible", 420)
    expect readable.ok to be yes
    set fs to readable.fs
    set open_lk to SimVfs.fs_lookup(fs, "/public.bin")
    expect open_lk.ok to be yes
    expect open_lk.inode.blocks[0].data to be "visible"
    set inner to fs
    set vfs to SimVfs.vfs_new()
    set mounted to SimVfs.fs_mount(vfs, "/mnt/secure", inner)
    expect mounted.ok to be yes
    set vfs to mounted.fs
    set vlook to SimVfs.vfs_lookup(vfs, "/mnt/secure/secret.bin")
    expect vlook.ok to be no
    expect vlook.reason to be "not_readable"
    expect vlook.inode is nothing to be yes
    expect vlook.blocks is nothing to be yes
    set any_lk to SimVfs.fs_lookup_any(vfs, "/mnt/secure/secret.bin")
    expect any_lk.ok to be no
    expect any_lk.reason to be "not_readable"
    expect any_lk.inode is nothing to be yes
    expect any_lk.blocks is nothing to be yes
    set vopen to SimVfs.vfs_lookup(vfs, "/mnt/secure/public.bin")
    expect vopen.ok to be yes
    expect vopen.inode.blocks[0].data to be "visible"
end

test "tmpfs-vfs: exported tree and mount-graph walkers reject cycles deterministically"
    import SimVfs
    set node to {id: 7, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set kids to []
    set kids to push(kids, node)
    set node.children to kids
    expect SimVfs.tree_contains_id(node, 99) to be no
    expect SimVfs.tree_contains_id(node, 7) to be yes
    set rootfs to SimVfs.tmpfs_new()
    set rootfs.mounts to [{path: "/mnt/c", fs: rootfs}]
    expect length(SimVfs.fs_collect_ids(rootfs)) to be 0
    set shared to SimVfs.tmpfs_new()
    set dagfs to SimVfs.tmpfs_new()
    set dagfs.mounts to [{path: "/mnt/a", fs: shared}, {path: "/mnt/b", fs: shared}]
    expect length(SimVfs.fs_collect_ids(dagfs)) to be 0
    expect SimVfs.fs_collect_ids(nothing) to be []
end

test "tmpfs-vfs: direct block helpers and tarfs import enforce bounded materialization"
    import SimVfs
    set inode to {id: 1, kind: "file", name: "f", mode: 420, size: 3, data: "", blocks: [{start: 0, data: "abc"}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(inode, 0, 1048577)) to be 0
    expect length(SimVfs.blocks_read_bytes(inode, 0, 9007199254740992)) to be 0
    expect length(SimVfs.blocks_read_bytes(inode, -1, 2)) to be 0
    expect length(SimVfs.blocks_read_bytes(inode, 1.5, 2)) to be 0
    expect length(SimVfs.blocks_read_bytes(inode, 1, 2.5)) to be 0
    expect length(SimVfs.blocks_read_bytes(nothing, 0, 1)) to be 0
    set rd to SimVfs.blocks_read_bytes(inode, 1, 3)
    expect length(rd) to be 3
    expect rd[0] to be 98
    expect rd[1] to be 99
    expect rd[2] to be 0
    set big to "a"
    set big_i to 0
    while big_i < 20
        set big to big + big
        set big_i to big_i + 1
    end
    set big to big + "z"
    expect length(bytes_from_text(big)) to be 1048577
    expect SimVfs.blocks_write([{start: 0, data: "a"}], 0, bytes_from_text(big)) is nothing to be yes
    expect length(SimVfs.tar_split_fields(big)) to be 0
    set imp_huge to SimVfs.tarfs_import_with(big, 1073741824, 8)
    expect imp_huge.ok to be no
    expect imp_huge.reason to be "too_large"
    expect imp_huge.fs.import_ok to be no
    expect imp_huge.fs.import_error_count to be 1
    expect imp_huge.fs.import_errors[0].reason to be "too_large"
    expect SimVfs.fs_valid(imp_huge.fs) to be yes
    set many_lines to []
    set line_i to 0
    while line_i < 4100
        set many_lines to push(many_lines, "a:1")
        set line_i to line_i + 1
    end
    set imp_lines to SimVfs.tarfs_import_with(join(many_lines, "\n"), 1073741824, 8)
    expect imp_lines.ok to be no
    expect imp_lines.reason to be "too_large"
    expect SimVfs.fs_valid(imp_lines.fs) to be yes
    set colon_parts to []
    set colon_i to 0
    while colon_i < 2000
        set colon_parts to push(colon_parts, ":")
        set colon_i to colon_i + 1
    end
    set colons to join(colon_parts, "")
    set imp_colons to SimVfs.tarfs_import_with("colon.txt:" + colons + "\ncaf\u00e9.txt:\u00e9:\u00e9\n", 20000, 8)
    expect imp_colons.ok to be yes
    expect SimVfs.fs_read_file(imp_colons.fs, "/colon.txt").data to be colons
    expect SimVfs.fs_read_file(imp_colons.fs, "/caf\u00e9.txt").data to be "\u00e9:\u00e9"
    expect SimVfs.fs_valid(imp_colons.fs) to be yes
end

test "tmpfs-vfs: fs_echo clone failures detach and root fs_set_inode enforces invariants"
    import SimVfs
    set bad to SimVfs.tmpfs_new()
    set bad_root to bad.root
    set bad_root.children to "bad"
    set bad.root to bad_root
    set echoed to SimVfs.fs_echo(bad)
    expect echoed.ok to be no
    expect echoed.reason to be "bad_fs"
    expect echoed.kind to be "invalid"
    set echoed.kind to "mutated"
    set echoed_root to echoed.root
    set echoed_root.id to 999
    set echoed.root to echoed_root
    expect bad.kind to be "tmpfs"
    expect bad.root.id to be 1
    set echoed2 to SimVfs.fs_echo(bad)
    expect echoed2.kind to be "invalid"
    expect echoed2.root.id to be 0
    set fs to SimVfs.tmpfs_new_with(64, 8)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    expect SimVfs.fs_valid(fs) to be yes
    set same_root to SimVfs.inode_clone(fs.root)
    set same_res to SimVfs.fs_set_inode(fs, "/", same_root)
    expect same_res.ok to be yes
    expect SimVfs.fs_valid(same_res.fs) to be yes
    set changed_root to SimVfs.inode_clone(fs.root)
    set changed_root.mode to 448
    set changed_res to SimVfs.fs_set_inode(fs, "/", changed_root)
    expect changed_res.ok to be yes
    expect SimVfs.fs_valid(changed_res.fs) to be yes
    expect changed_res.fs.root.mode to be 448
    expect fs.root.mode to be 493
    set bad_id_root to SimVfs.inode_clone(fs.root)
    set bad_id_root.id to fs.root.id + 50
    set bad_id_res to SimVfs.fs_set_inode(fs, "/", bad_id_root)
    expect bad_id_res.ok to be no
    expect bad_id_res.reason to be "bad_inode"
    set ghost to {id: fs.next_inode, kind: "file", name: "ghost", mode: 420, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set ghost_root to SimVfs.inode_clone(fs.root)
    set ghost_kids to push(ghost_root.children, ghost)
    set ghost_root.children to ghost_kids
    set ghost_res to SimVfs.fs_set_inode(fs, "/", ghost_root)
    expect ghost_res.ok to be no
    expect ghost_res.reason to be "bad_fs"
    expect SimVfs.fs_valid(fs) to be yes
end


test "tmpfs-vfs: remounted orphan descriptors enforce old quota and avoid inode id collisions"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 6, 8).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/first.txt", "first").fs
    set mop to SimVfs.vfs_open(vfs, "/mnt/a/first.txt", 2)
    expect mop.ok to be yes
    set vfs to mop.fs
    set rem to SimVfs.vfs_mount(vfs, "/mnt/a", SimVfs.tmpfs_new())
    expect rem.ok to be yes
    set vfs to rem.fs
    expect SimVfs.fs_valid(vfs) to be yes
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/first.txt").ok to be no
    set fresh to SimVfs.vfs_write_file(vfs, "/mnt/a/new.txt", "new")
    expect fresh.ok to be yes
    set vfs to fresh.fs
    expect SimVfs.fs_valid(vfs) to be yes
    expect SimVfs.resolve_mount(vfs, "/mnt/a").fs.inodes_used to be 2
    expect SimVfs.vfs_lookup(vfs, "/mnt/a/new.txt").inode.id to be 2
    set rd0 to SimVfs.vfs_read_fd(vfs, mop.fd, 5)
    expect rd0.ok to be yes
    expect rd0.data to be "first"
    set vfs to rd0.fs
    set sk5 to SimVfs.vfs_seek(vfs, mop.fd, 5)
    set vfs to sk5.fs
    set wr6 to SimVfs.vfs_write_fd(vfs, mop.fd, "X")
    expect wr6.ok to be yes
    set vfs to wr6.fs
    expect SimVfs.fs_valid(vfs) to be yes
    set sk6 to SimVfs.vfs_seek(vfs, mop.fd, 6)
    set vfs to sk6.fs
    set over to SimVfs.vfs_write_fd(vfs, mop.fd, "Y")
    expect over.ok to be no
    expect over.reason to be "no_space"
    set vfs to over.fs
    expect SimVfs.fs_valid(vfs) to be yes
    set rd1seek to SimVfs.vfs_seek(vfs, mop.fd, 0)
    set vfs to rd1seek.fs
    set rd1 to SimVfs.vfs_read_fd(vfs, mop.fd, 6)
    expect rd1.ok to be yes
    expect rd1.data to be "firstX"
    set vfs to rd1.fs
    set cl to SimVfs.vfs_close(vfs, mop.fd)
    expect cl.ok to be yes
    expect SimVfs.fs_valid(cl.fs) to be yes
    expect SimVfs.vfs_read_file(cl.fs, "/mnt/a/first.txt").ok to be no
    expect SimVfs.vfs_write_file(cl.fs, "/mnt/a/new.txt", "new").ok to be yes
end

test "tmpfs-vfs: remounted detached unlinked descriptors retain quota until last close"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/q", 8, 8).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/q/gone.txt", "abc").fs
    set op1 to SimVfs.vfs_open(vfs, "/mnt/q/gone.txt", 2)
    set vfs to op1.fs
    set op2 to SimVfs.vfs_open(vfs, "/mnt/q/gone.txt", 2)
    set vfs to op2.fs
    set rm to SimVfs.vfs_unlink(vfs, "/mnt/q/gone.txt")
    expect rm.ok to be yes
    set vfs to rm.fs
    set rem to SimVfs.vfs_mount(vfs, "/mnt/q", SimVfs.tmpfs_new())
    expect rem.ok to be yes
    set vfs to rem.fs
    expect SimVfs.fs_valid(vfs) to be yes
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/q/new.txt", "ok").fs
    expect SimVfs.fs_valid(vfs) to be yes
    set sk to SimVfs.vfs_seek(vfs, op1.fd, 3)
    set vfs to sk.fs
    set okwr to SimVfs.vfs_write_fd(vfs, op1.fd, "12345")
    expect okwr.ok to be yes
    set vfs to okwr.fs
    expect SimVfs.fs_valid(vfs) to be yes
    set sk2 to SimVfs.vfs_seek(vfs, op2.fd, 8)
    set vfs to sk2.fs
    set over to SimVfs.vfs_write_fd(vfs, op2.fd, "123456")
    expect over.ok to be no
    expect over.reason to be "no_space"
    set vfs to over.fs
    expect SimVfs.fs_valid(vfs) to be yes
    set c1 to SimVfs.vfs_close(vfs, op1.fd)
    expect c1.ok to be yes
    set vfs to c1.fs
    expect SimVfs.fs_valid(vfs) to be yes
    set c2 to SimVfs.vfs_close(vfs, op2.fd)
    expect c2.ok to be yes
    set vfs to c2.fs
    expect SimVfs.fs_valid(vfs) to be yes
    expect SimVfs.vfs_read_file(vfs, "/mnt/q/new.txt").data to be "ok"
end

test "tmpfs-vfs: fd writes reject over-limit payloads before materialization"
    import SimVfs
    set big to "a"
    set big_i to 0
    while big_i < 16
        set big to big + big
        set big_i to big_i + 1
    end
    expect length(big) to be 65536
    set over to big + "b"
    expect length(over) to be 65537
    set fs to SimVfs.tmpfs_new_with(1073741824, 8)
    set fs to SimVfs.fs_write_file(fs, "/io.bin", "", 420).fs
    set op to SimVfs.fs_open(fs, "/io.bin", 2)
    expect op.ok to be yes
    set fs to op.fs
    set failw to SimVfs.fs_write_fd(fs, op.fd, over)
    expect failw.ok to be no
    expect failw.reason to be "too_large"
    expect failw.fs.bytes_used to be 0
    expect SimVfs.fs_stat(failw.fs, "/io.bin").size to be 0
    expect SimVfs.fs_valid(failw.fs) to be yes
    set fs to failw.fs
    set okw to SimVfs.fs_write_fd(fs, op.fd, big)
    expect okw.ok to be yes
    expect okw.written to be 65536
    expect okw.fs.bytes_used to be 65536
    expect SimVfs.fs_valid(okw.fs) to be yes
    set fs to okw.fs
    set sk to SimVfs.fs_seek(fs, op.fd, 65536)
    set fs to sk.fs
    set failw2 to SimVfs.fs_write_fd(fs, op.fd, over)
    expect failw2.ok to be no
    expect failw2.reason to be "too_large"
    expect failw2.fs.bytes_used to be 65536
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/io", 1073741824, 8).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/io/f", "", 420).fs
    set vop to SimVfs.vfs_open(vfs, "/mnt/io/f", 2)
    set vfs to vop.fs
    set vfail to SimVfs.vfs_write_fd(vfs, vop.fd, over)
    expect vfail.ok to be no
    expect vfail.reason to be "too_large"
    expect SimVfs.fs_valid(vfail.fs) to be yes
    expect SimVfs.resolve_mount(vfail.fs, "/mnt/io/f").fs.bytes_used to be 0
end

test "tmpfs-vfs: filesystem metadata and inode boundaries are validated on late snapshots"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    expect SimVfs.fs_valid(fs) to be yes
    set bad_reason to fs
    set bad_reason.reason to ""
    expect SimVfs.fs_valid(bad_reason) to be no
    set bad_count to fs
    set bad_count.import_error_count to 1
    expect SimVfs.fs_valid(bad_count) to be no
    set bad_errors to fs
    set bad_errors.errors to [{line: 1, name: "", reason: ""}]
    set bad_errors.error_count to 1
    expect SimVfs.fs_valid(bad_errors) to be no
    set bad_import to fs
    set bad_import.import_ok to no
    set bad_import.import_errors to [{line: 1, name: "", reason: "bad_line"}]
    set bad_import.import_error_count to 1
    set bad_import.errors to [{line: 1, name: "", reason: "different"}]
    set bad_import.error_count to 1
    expect SimVfs.fs_valid(bad_import) to be no
    set tar to SimVfs.tarfs_new("badline")
    expect SimVfs.fs_valid(tar) to be yes
    set bad_tar to tar
    set bad_tar.error_count to 0
    expect SimVfs.fs_valid(bad_tar) to be no
    set boundary to fs
    set r to boundary.root
    set kids to r.children
    set a to kids[0]
    set a.id to boundary.next_inode
    set kids to SimVfs.list_set(kids, 0, a)
    set r.children to kids
    set boundary.root to r
    expect SimVfs.fs_valid(boundary) to be no
end

test "tmpfs-vfs: mount snapshots require normalized non-root paths"
    import SimVfs
    set leaf to SimVfs.tmpfs_new()
    set good to SimVfs.mount_clone_depth({path: "/mnt/a", fs: leaf}, 0)
    expect good is not nothing to be yes
    expect good.path to be "/mnt/a"
    expect SimVfs.fs_valid(good.fs) to be yes
    expect SimVfs.mount_clone_depth({path: "/", fs: leaf}, 0) is nothing to be yes
    expect SimVfs.mount_clone_depth({path: "mnt/a", fs: leaf}, 0) is nothing to be yes
    expect SimVfs.mount_clone_depth({path: "/mnt//a", fs: leaf}, 0) is nothing to be yes
    expect SimVfs.mount_clone_depth({path: "/mnt/../a", fs: leaf}, 0) is nothing to be yes
    expect SimVfs.mount_clone_depth({path: "/mnt/a/", fs: leaf}, 0) is nothing to be yes
end

test "tmpfs-vfs: dotdot paths cannot escape a mount boundary"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.vfs_write_file(vfs, "/root.txt", "root").fs
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 1024, 16).fs
    set vfs to SimVfs.vfs_mkdir(vfs, "/mnt/a/dir").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/file.txt", "inside").fs
    set internal to SimVfs.vfs_read_file(vfs, "/mnt/a/dir/../file.txt")
    expect internal.ok to be yes
    expect internal.data to be "inside"
    set esc to SimVfs.vfs_read_file(vfs, "/mnt/a/../root.txt")
    expect esc.ok to be no
    expect esc.reason to be "bad_path"
    expect SimVfs.vfs_lookup(vfs, "/mnt/a/../root.txt").reason to be "bad_path"
    expect SimVfs.vfs_list(vfs, "/mnt/a/..").reason to be "bad_path"
    expect SimVfs.vfs_write_file(vfs, "/mnt/a/../new.txt", "x").reason to be "bad_path"
    expect SimVfs.vfs_mkdir(vfs, "/mnt/a/../dir").reason to be "bad_path"
    expect SimVfs.vfs_mkdir_p(vfs, "/mnt/a/../p/q").reason to be "bad_path"
    expect SimVfs.vfs_mkdev(vfs, "/mnt/a/../dev", "uart").reason to be "bad_path"
    expect SimVfs.vfs_unlink(vfs, "/mnt/a/../root.txt").reason to be "bad_path"
    expect SimVfs.vfs_open(vfs, "/mnt/a/../root.txt", 0).reason to be "bad_path"
    expect SimVfs.fs_mounted(vfs, "/mnt/a/..") to be no
    expect SimVfs.vfs_read_file(vfs, "/root.txt").data to be "root"
    expect SimVfs.fs_valid(vfs) to be yes
end


test "tmpfs-vfs: cloned extents enforce per-extent split bounds and negative edit starts"
    import SimVfs
    expect SimVfs.blocks_valid([{start: 0, data: "abc"}], 3) to be yes
    expect SimVfs.blocks_valid([{start: -1, data: "a"}], 1) to be no
    set neg_edit to SimVfs.blocks_edit_check([{start: -1, data: "a"}], 0, 1)
    expect neg_edit.ok to be no
    expect neg_edit.reason to be "bad_fs"
    set ok_edit to SimVfs.blocks_edit_check([{start: 0, data: "abc"}], 0, 1)
    expect ok_edit.ok to be yes
    set big to "a"
    set big_i to 0
    while big_i < 21
        set big to big + big
        set big_i to big_i + 1
    end
    set big to big + "a"
    expect length(bytes_from_text(big)) to be 2097153
    set bad_inode to {id: 2, kind: "file", name: "oversize.bin", mode: 420, size: 2097153, data: "", blocks: [{start: 0, data: big}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(bad_inode) is nothing to be yes
    set bad_type_inode to {id: 3, kind: "file", name: "bad.bin", mode: 420, size: 1, data: "", blocks: [{start: 0, data: 7}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(bad_type_inode) is nothing to be yes
end

test "tmpfs-vfs: UTF-8 byte validators pre-validate malformed lookahead elements"
    import SimVfs
    expect SimVfs.utf8_bytes_valid_any([194, "x"]) to be no
    expect SimVfs.utf8_bytes_valid_any([224, nothing, 128]) to be no
    expect SimVfs.utf8_bytes_valid_any([240, 144, 128, 1.5]) to be no
    expect SimVfs.utf8_bytes_valid_any([195, 169]) to be yes
    expect SimVfs.path_bytes_valid([194, "x"]) to be no
    expect SimVfs.path_bytes_valid([224, nothing, 128]) to be no
    expect SimVfs.path_bytes_valid([47, 97, 300]) to be no
    expect SimVfs.path_bytes_valid([47, 97, 195, 169]) to be yes
    expect SimVfs.path_bytes_valid([47, 97, 195]) to be no
end

test "tmpfs-vfs: Unicode singleton canonical equivalents are rejected"
    import SimVfs
    expect SimVfs.path_bytes_valid([47, 97, 226, 132, 171]) to be no
    expect SimVfs.path_bytes_valid([47, 97, 226, 132, 166]) to be no
    expect SimVfs.path_bytes_valid([47, 97, 226, 132, 170]) to be no
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 132, 171])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 132, 166])) to be ""
    expect SimVfs.normalize_path(bytes_text([47, 97, 226, 132, 170])) to be ""
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 226, 132, 171]), "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 226, 132, 166]), "x", 420).reason to be "bad_path"
    expect SimVfs.fs_write_file(fs, bytes_text([47, 97, 226, 132, 170]), "x", 420).reason to be "bad_path"
end

test "tmpfs-vfs: existing file updates do not require parent write permission"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_mkdir(fs, "/locked").fs
    set fs to SimVfs.fs_write_file(fs, "/locked/inside.txt", "old", 420).fs
    set root to fs.root
    set kids to root.children
    set locked to kids[0]
    set locked.mode to 365
    set kids to SimVfs.list_set(kids, 0, locked)
    set root.children to kids
    set fs.root to root
    set upd to SimVfs.fs_write_file(fs, "/locked/inside.txt", "updated", 420)
    expect upd.ok to be yes
    expect SimVfs.fs_read_file(upd.fs, "/locked/inside.txt").data to be "updated"
    expect SimVfs.fs_valid(upd.fs) to be yes
    expect SimVfs.fs_write_file(upd.fs, "/locked/new.txt", "x", 420).reason to be "not_writable"
    expect SimVfs.fs_mkdir(upd.fs, "/locked/sub").reason to be "not_writable"
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.fs_mount(vfs, "/mnt/lock", upd.fs).fs
    set vupd to SimVfs.vfs_write_file(vfs, "/mnt/lock/locked/inside.txt", "via-vfs")
    expect vupd.ok to be yes
    expect SimVfs.vfs_read_file(vupd.fs, "/mnt/lock/locked/inside.txt").data to be "via-vfs"
    expect SimVfs.vfs_write_file(vupd.fs, "/mnt/lock/locked/new.txt", "x").reason to be "not_writable"
end

test "tmpfs-vfs: adversarial nested fan-out trees fail tree validation within bounded work"
    import SimVfs
    set leaf to {id: 2, kind: "file", name: "leaf", mode: 420, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set node to leaf
    set level to 0
    while level < 24
        set kids to []
        set k to 0
        while k < 1024
            set kids to push(kids, node)
            set k to k + 1
        end
        set node to {id: 2, kind: "dir", name: "fan", mode: 493, size: 0, data: "", blocks: [], children: kids, target: "", dev_expose: no, owner_id: 0}
        set level to level + 1
    end
    set fs to SimVfs.tmpfs_new()
    set root to fs.root
    set root.children to [node]
    set fs.root to root
    expect SimVfs.fs_valid(fs) to be no
    expect SimVfs.fs_lookup(fs, "/fan/leaf").reason to be "bad_fs"
end

test "tmpfs-vfs: Unicode noncharacters across BMP and supplementary planes are rejected"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set tails to [
        [239, 183, 144],
        [239, 183, 175],
        [239, 191, 176],
        [239, 191, 184],
        [239, 191, 190],
        [239, 191, 191],
        [240, 159, 191, 190],
        [240, 159, 191, 191],
        [244, 143, 191, 190],
        [244, 143, 191, 191]
    ]
    for each tail in tails
        set pbytes to [47, 97]
        for each b in tail
            set pbytes to push(pbytes, b)
        end
        expect SimVfs.path_bytes_valid(pbytes) to be no
        expect SimVfs.normalize_path(bytes_text(pbytes)) to be ""
        expect SimVfs.fs_write_file(fs, bytes_text(pbytes), "x", 420).reason to be "bad_path"
    end
end

test "tmpfs-vfs: Greek and Cyrillic homoglyphs are intentionally allowed without collision"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set paths to [
        bytes_text([47, 97]),
        bytes_text([47, 208, 176]),
        bytes_text([47, 206, 177]),
        bytes_text([47, 207, 191]),
        bytes_text([47, 208, 190])
    ]
    set contents to ["latin-a", "cyrillic-a", "greek-alpha", "greek-omicron", "cyrillic-o"]
    set i to 0
    while i < length(paths)
        set p to paths[i]
        expect SimVfs.normalize_path(p) to be p
        set wr to SimVfs.fs_write_file(fs, p, contents[i], 420)
        expect wr.ok to be yes
        set fs to wr.fs
        set i to i + 1
    end
    set i to 0
    while i < length(paths)
        expect SimVfs.fs_read_file(fs, paths[i]).data to be contents[i]
        set i to i + 1
    end
    set listed to SimVfs.fs_list(fs, "/")
    expect listed.ok to be yes
    expect length(listed.entries) to be 5
    expect SimVfs.fs_valid(fs) to be yes
end

test "tmpfs-vfs: mount updates reject malformed original and nested VFS trees"
    import SimVfs
    set base to SimVfs.vfs_new()
    set base to SimVfs.tmpfs_mount_with(base, "/mnt/a", 64, 8).fs
    set base to SimVfs.tmpfs_mount_with(base, "/mnt/a/sub", 64, 8).fs
    set base to SimVfs.vfs_write_file(base, "/mnt/a/f.txt", "safe").fs
    set replacement to SimVfs.tmpfs_new()
    set replacement to SimVfs.fs_write_file(replacement, "/new.txt", "new", 420).fs
    expect SimVfs.fs_valid(base) to be yes
    set bad_mount to SimVfs.fs_echo(base)
    set bm to bad_mount.mounts
    set bm0 to bm[0]
    set bm0.path to 7
    set bm to SimVfs.list_set(bm, 0, bm0)
    set bad_mount.mounts to bm
    expect SimVfs.vfs_update_mount_fs(bad_mount, "/mnt/a", replacement).reason to be "bad_fs"
    expect SimVfs.vfs_update_mount_fs(bad_mount, "/mnt/a/sub/x", replacement).reason to be "bad_fs"
    expect SimVfs.vfs_update_mount_fs_raw(bad_mount, "/mnt/a", replacement).reason to be "bad_fs"
    set nested_bad to SimVfs.fs_echo(base)
    set nm to nested_bad.mounts
    set nm0 to nm[0]
    set nmfs to nm0.fs
    set inner_mounts to nmfs.mounts
    set im0 to inner_mounts[0]
    set im0.fs to 9
    set inner_mounts to SimVfs.list_set(inner_mounts, 0, im0)
    set nmfs.mounts to inner_mounts
    set nm0.fs to nmfs
    set nm to SimVfs.list_set(nm, 0, nm0)
    set nested_bad.mounts to nm
    expect SimVfs.vfs_update_mount_fs(nested_bad, "/mnt/a/sub/x", replacement).reason to be "bad_fs"
    expect SimVfs.vfs_update_mount_fs_raw(nested_bad, "/mnt/a/sub/x", replacement).reason to be "bad_fs"
    expect SimVfs.vfs_update_mount_fs(base, nothing, replacement).reason to be "bad_path"
    expect SimVfs.vfs_update_mount_fs(base, 7, replacement).reason to be "bad_path"
    expect SimVfs.vfs_read_file(base, "/mnt/a/f.txt").data to be "safe"
    set ok to SimVfs.vfs_update_mount_fs(base, "/mnt/a", replacement)
    expect ok.ok to be yes
    expect SimVfs.vfs_read_file(ok.fs, "/mnt/a/new.txt").data to be "new"
end

test "tmpfs-vfs: tarfs error metadata is deep-cloned and budgeted"
    import SimVfs
    set imp to SimVfs.tarfs_import("ok.txt:hi\nmalformed\nother.txt:yo\n")
    set fs to imp.fs
    expect SimVfs.fs_valid(fs) to be yes
    set snap to SimVfs.fs_echo(fs)
    set clone to SimVfs.fs_clone(fs)
    expect clone is nothing to be no
    expect snap.import_errors[0].reason to be "malformed_line"
    expect snap.errors[0].reason to be "malformed_line"
    set orig_name to fs.errors[0].name
    set se to snap.import_errors[0]
    set se.reason to "tampered"
    set snap.import_errors to SimVfs.list_set(snap.import_errors, 0, se)
    expect snap.import_errors[0].reason to be "tampered"
    expect fs.import_errors[0].reason to be "malformed_line"
    expect snap.errors[0].reason to be "malformed_line"
    set se2 to clone.errors[0]
    set se2.name to "tampered2"
    set clone.errors to SimVfs.list_set(clone.errors, 0, se2)
    expect clone.errors[0].name to be "tampered2"
    expect fs.errors[0].name to be orig_name
    expect clone.import_errors[0].name to be orig_name
    set bad_clone to SimVfs.fs_echo(fs)
    set bad_clone.import_error_count to 0
    expect SimVfs.fs_clone(bad_clone) is nothing to be yes
    set bad_meta to SimVfs.tarfs_new("badline")
    set bad_meta.import_errors to [{line: 1, name: "", reason: ""}]
    expect SimVfs.fs_valid(bad_meta) to be no
    expect SimVfs.fs_clone(bad_meta) is nothing to be yes
    expect SimVfs.fs_errors_clone(nothing) is nothing to be yes
    expect SimVfs.fs_errors_clone([{line: 1, name: "", reason: ""}]) is nothing to be yes
    expect SimVfs.fs_errors_clone([{line: 4097, name: "", reason: "x"}]) is nothing to be yes
    set many to []
    set mi to 0
    while mi < 4096
        set many to push(many, {line: 1, name: "", reason: "malformed_line"})
        set mi to mi + 1
    end
    expect SimVfs.fs_errors_clone(many) is nothing to be no
    expect length(SimVfs.fs_errors_clone(many)) to be 4096
    set overmany to push(many, {line: 1, name: "", reason: "malformed_line"})
    expect SimVfs.fs_errors_clone(overmany) is nothing to be yes
end

test "tmpfs-vfs: update remount retains open descriptors under the old mounted quota"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 8, 8).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/old.txt", "abc").fs
    set op to SimVfs.vfs_open(vfs, "/mnt/a/old.txt", 2)
    expect op.ok to be yes
    set vfs to op.fs
    set up to SimVfs.vfs_update_mount_fs(vfs, "/mnt/a", SimVfs.tmpfs_new())
    expect up.ok to be yes
    set vfs to up.fs
    expect SimVfs.fs_valid(vfs) to be yes
    expect SimVfs.vfs_read_file(vfs, "/mnt/a/old.txt").ok to be no
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/new.txt", "N").fs
    expect SimVfs.resolve_mount(vfs, "/mnt/a").fs.bytes_used to be 1
    set rd0 to SimVfs.vfs_read_fd(vfs, op.fd, 3)
    expect rd0.ok to be yes
    expect rd0.data to be "abc"
    set vfs to rd0.fs
    set sk to SimVfs.vfs_seek(vfs, op.fd, 3)
    expect sk.ok to be yes
    set vfs to sk.fs
    set app to SimVfs.vfs_write_fd(vfs, op.fd, "12345")
    expect app.ok to be yes
    set vfs to app.fs
    expect SimVfs.fs_valid(vfs) to be yes
    expect SimVfs.resolve_mount(vfs, "/mnt/a").fs.bytes_used to be 1
    set sk8 to SimVfs.vfs_seek(vfs, op.fd, 8)
    expect sk8.ok to be yes
    set vfs to sk8.fs
    set over to SimVfs.vfs_write_fd(vfs, op.fd, "X")
    expect over.ok to be no
    expect over.reason to be "no_space"
    set vfs to over.fs
    expect SimVfs.fs_valid(vfs) to be yes
    set cl to SimVfs.vfs_close(vfs, op.fd)
    expect cl.ok to be yes
    expect SimVfs.fs_valid(cl.fs) to be yes
    expect SimVfs.resolve_mount(cl.fs, "/mnt/a").fs.bytes_used to be 1
end

test "tmpfs-vfs: mount traversal permissions gate resolve fs_mount and updates"
    import SimVfs
    set base to SimVfs.vfs_new()
    set base to SimVfs.tmpfs_mount_with(base, "/mnt/a", 64, 8).fs
    set base to SimVfs.vfs_write_file(base, "/mnt/a/f.txt", "safe").fs
    set replacement to SimVfs.tmpfs_new()
    set bad_anc to SimVfs.fs_echo(base)
    set aroot to bad_anc.root
    set akids to aroot.children
    set ai to 0
    while ai < length(akids)
        set akid to akids[ai]
        if akid.name is "mnt" then
            set akid.mode to 0
        end
        set akids to SimVfs.list_set(akids, ai, akid)
        set ai to ai + 1
    end
    set aroot.children to akids
    set bad_anc.root to aroot
    expect SimVfs.fs_valid(bad_anc) to be yes
    expect SimVfs.resolve_mount(bad_anc, "/mnt/a/f.txt").reason to be "not_searchable"
    expect SimVfs.resolve_mount(bad_anc, "/mnt/a/f.txt").mounted to be no
    expect SimVfs.fs_mount(bad_anc, "/mnt/a/newmount", replacement).reason to be "not_searchable"
    expect SimVfs.tmpfs_mount(bad_anc, "/mnt/a/newmount2").reason to be "not_searchable"
    expect SimVfs.vfs_read_file(bad_anc, "/mnt/a/f.txt").reason to be "not_searchable"
    expect SimVfs.vfs_update_mount_fs(bad_anc, "/mnt/a", replacement).reason to be "not_searchable"
    expect SimVfs.vfs_update_mount_fs(bad_anc, "/mnt/a/sub/new", replacement).reason to be "not_searchable"
    set bad_mp to SimVfs.fs_echo(base)
    set broot to bad_mp.root
    set bkids to broot.children
    set bi to 0
    while bi < length(bkids)
        set bk to bkids[bi]
        if bk.name is "mnt" then
            set mkids to bk.children
            set mj to 0
            while mj < length(mkids)
                set mca to mkids[mj]
                if mca.name is "a" then
                    set mca.mode to 0
                end
                set mkids to SimVfs.list_set(mkids, mj, mca)
                set mj to mj + 1
            end
            set bk.children to mkids
        end
        set bkids to SimVfs.list_set(bkids, bi, bk)
        set bi to bi + 1
    end
    set broot.children to bkids
    set bad_mp.root to broot
    expect SimVfs.fs_valid(bad_mp) to be yes
    expect SimVfs.resolve_mount(bad_mp, "/mnt/a/f.txt").reason to be "not_searchable"
    expect SimVfs.fs_mount(bad_mp, "/mnt/a/newmount", replacement).reason to be "not_searchable"
    expect SimVfs.tmpfs_mount(bad_mp, "/mnt/a/newmount2").reason to be "not_searchable"
    expect SimVfs.vfs_update_mount_fs(bad_mp, "/mnt/a", replacement).reason to be "not_searchable"
end

test "tmpfs-vfs: malformed extent lengths and external refs fail closed"
    import SimVfs
    expect SimVfs.blocks_valid([{start: 0, data: "abc"}], 3) to be yes
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: 3}], 3) to be yes
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: nothing}], 3) to be yes
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: 2}], 3) to be no
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: 4}], 4) to be no
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: 0}], 3) to be no
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: -1}], 3) to be no
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: 3.5}], 3) to be no
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: "3"}], 3) to be no
    set bad_len_inode to {id: 2, kind: "file", name: "badlen.bin", mode: 420, size: 3, data: "", blocks: [{start: 0, data: "abc", len: 2}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(bad_len_inode) is nothing to be yes
    set good_len_inode to {id: 2, kind: "file", name: "goodlen.bin", mode: 420, size: 3, data: "", blocks: [{start: 0, data: "abc"}], children: [], target: "", dev_expose: no, owner_id: 0}
    set cloned to SimVfs.inode_clone(good_len_inode)
    expect cloned is not nothing to be yes
    expect cloned.blocks[0].len to be 3
    expect SimVfs.external_refs_update(nothing, 1, 0) is nothing to be yes
    expect SimVfs.external_refs_update([7], 1, 0) is nothing to be yes
    expect SimVfs.external_refs_update([{id: "x", size: 0}], 1, 0) is nothing to be yes
    expect SimVfs.external_refs_update([{id: 1}], 1, 0) is nothing to be yes
    expect SimVfs.external_refs_update([{id: 1, size: 0}, {id: 1, size: 0}], 1, 0) is nothing to be yes
    expect SimVfs.external_refs_update([{id: 1, size: 0}], 1, -1) is nothing to be yes
    set updated to SimVfs.external_refs_update([{id: 1, size: 0}, {id: 2, size: 4}], 1, 5)
    expect length(updated) to be 2
    expect updated[0].size to be 5
    expect updated[1].size to be 4
    expect SimVfs.external_refs_remove(nothing, 1) is nothing to be yes
    expect SimVfs.external_refs_remove([7], 1) is nothing to be yes
    expect SimVfs.external_refs_remove([{id: 1}], 1) is nothing to be yes
    set removed to SimVfs.external_refs_remove([{id: 1, size: 0}, {id: 2, size: 4}], 1)
    expect length(removed) to be 1
    expect removed[0].id to be 2
end

test "tmpfs-vfs: mount boundary depth exhaustion fails closed"
    import SimVfs
    set deep_path to ""
    set di to 0
    while di < 10
        set deep_path to deep_path + "/mnt/m"
        set di to di + 1
    end
    set deep_path to deep_path + "/.."
    set curfs to SimVfs.tmpfs_new()
    set di to 0
    while di < 10
        set parentfs to SimVfs.tmpfs_new()
        set parentfs.mounts to [{path: "/mnt/m", fs: curfs}]
        set curfs to parentfs
        set di to di + 1
    end
    set prep to SimVfs.vfs_path_prepare(curfs, deep_path)
    expect prep.ok to be no
    expect prep.reason to be "bad_path"
end


test "tmpfs-vfs: mutating traversal propagates ancestor-only permission reasons"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_mkdir_p(fs, "/locked/sub").fs
    set fs to SimVfs.fs_write_file(fs, "/locked/sub/inside.txt", "secret", 420).fs
    set root to fs.root
    set kids to root.children
    set locked to kids[0]
    expect locked.name to be "locked"
    set locked.mode to 0
    set kids to SimVfs.list_set(kids, 0, locked)
    set root.children to kids
    set fs.root to root
    expect SimVfs.fs_write_file(fs, "/locked/sub/inside.txt", "changed", 420).reason to be "not_searchable"
    expect SimVfs.fs_write_file(fs, "/locked/sub/new.txt", "x", 420).reason to be "not_searchable"
    expect SimVfs.fs_mkdir(fs, "/locked/sub/newdir").reason to be "not_searchable"
    expect SimVfs.fs_mkdev(fs, "/locked/sub/dev", "null", 438).reason to be "not_searchable"
    expect SimVfs.fs_unlink(fs, "/locked/sub/inside.txt").reason to be "not_searchable"
    expect SimVfs.fs_mkdir_p(fs, "/locked/sub/deep/leaf").reason to be "not_searchable"
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.fs_mount(vfs, "/mnt/lock", fs).fs
    expect SimVfs.vfs_write_file(vfs, "/mnt/lock/locked/sub/new.txt", "x").reason to be "not_searchable"
    expect SimVfs.vfs_mkdir(vfs, "/mnt/lock/locked/sub/newdir").reason to be "not_searchable"
    expect SimVfs.vfs_mkdev(vfs, "/mnt/lock/locked/sub/dev", "null").reason to be "not_searchable"
    expect SimVfs.vfs_unlink(vfs, "/mnt/lock/locked/sub/inside.txt").reason to be "not_searchable"
end

test "tmpfs-vfs: append descriptors are write-only and open on write-only files"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/wo.txt", "base", 146).fs
    expect SimVfs.fs_open(fs, "/wo.txt", 0).reason to be "not_readable"
    set wop to SimVfs.fs_open(fs, "/wo.txt", 3)
    expect wop.ok to be yes
    set fs to wop.fs
    set wr to SimVfs.fs_write_fd(fs, wop.fd, "!")
    expect wr.ok to be yes
    expect wr.written to be 1
    set fs to wr.fs
    expect SimVfs.fs_read_file(fs, "/wo.txt").reason to be "not_readable"
    set sk to SimVfs.fs_seek(fs, wop.fd, 0)
    expect sk.ok to be yes
    set fs to sk.fs
    set deny to SimVfs.fs_read_fd(fs, wop.fd, 10)
    expect deny.ok to be no
    expect deny.reason to be "not_readable"
    set wr2 to SimVfs.fs_write_fd(fs, wop.fd, "?")
    expect wr2.ok to be yes
    set fs to SimVfs.fs_close(wr2.fs, wop.fd).fs
    set fs to SimVfs.fs_write_file(fs, "/ro.txt", "readonly", 292).fs
    expect SimVfs.fs_open(fs, "/ro.txt", 3).reason to be "not_writable"
    expect SimVfs.fs_open(fs, "/ro.txt", 2).ok to be no
    set fs to SimVfs.fs_write_file(fs, "/rw.txt", "ab", 420).fs
    set app to SimVfs.fs_open(fs, "/rw.txt", 3)
    expect app.ok to be yes
    set fs to app.fs
    set sk2 to SimVfs.fs_seek(fs, app.fd, 0)
    set fs to sk2.fs
    expect SimVfs.fs_read_fd(fs, app.fd, 2).reason to be "not_readable"
    set aw to SimVfs.fs_write_fd(fs, app.fd, "c")
    expect aw.ok to be yes
    expect aw.offset to be 3
    set fs to aw.fs
    set rop to SimVfs.fs_open(fs, "/rw.txt", 0)
    expect rop.ok to be yes
    expect SimVfs.fs_read_file(rop.fs, "/rw.txt").data to be "abc"
end

test "tmpfs-vfs: malformed UTF-8 paths are rejected by every validator and operation"
    import SimVfs
    set malformed to [
        [47, 192, 175, 97],
        [47, 192, 128],
        [47, 128],
        [47, 175],
        [47, 191],
        [47, 97, 128],
        [47, 97, 191, 98],
        [47, 194],
        [47, 224, 128],
        [47, 224, 160],
        [47, 224, 128, 128],
        [47, 225, 128],
        [47, 237, 160, 128],
        [47, 237, 191, 191],
        [47, 240, 128, 128, 128],
        [47, 240, 144, 128],
        [47, 241, 128, 128],
        [47, 244, 144, 128, 128],
        [47, 245, 128, 128, 128],
        [47, 193, 191],
        [47, 224, 159, 191],
        [47, 240, 143, 191, 191],
        [47, 237, 173, 191],
        [47, 237, 176, 128],
        [47, 237, 191, 191],
        [47, 246, 128, 128, 128],
        [47, 247, 191, 191, 191],
        [47, 128, 128],
        [47, 192],
        [47, 193],
        [47, 245],
        [47, 254],
        [47, 223],
        [47, 237, 159],
        [47, 238, 128],
        [47, 240, 144],
        [47, 241, 128, 128],
        [47, 244, 143, 191],
        [47, 194, 32],
        [47, 194, 127],
        [47, 224, 160, 32],
        [47, 226, 130, 32],
        [47, 240, 144, 128, 32],
        [47, 241, 128, 128, 40],
        [47, 111, 107, 226, 130],
        [47, 120, 240, 144, 128],
        [47, 255]
    ]
    set fs to SimVfs.tmpfs_new()
    set i to 0
    while i < length(malformed)
        set raw to malformed[i]
        expect SimVfs.path_bytes_valid(raw) to be no
        expect SimVfs.utf8_bytes_valid_any(raw) to be no
        expect SimVfs.fs_write_file(fs, raw, "x", 420).reason to be "bad_path"
        expect SimVfs.fs_mkdir(fs, raw).reason to be "bad_path"
        expect SimVfs.fs_mkdir_p(fs, raw).reason to be "bad_path"
        expect SimVfs.fs_lookup(fs, raw).reason to be "bad_path"
        expect SimVfs.fs_list(fs, raw).reason to be "bad_path"
        expect SimVfs.fs_open(fs, raw, 0).reason to be "bad_path"
        expect SimVfs.fs_unlink(fs, raw).reason to be "bad_path"
        set i to i + 1
    end

    expect SimVfs.path_bytes_valid([47, 244, 143, 191, 189]) to be no
    expect SimVfs.path_bytes_valid([47, 237, 159, 191]) to be no
    expect SimVfs.path_bytes_valid([47, 240, 160, 128, 128]) to be yes
    expect SimVfs.path_bytes_valid([47, 237, 158, 163]) to be yes
    set vfs to SimVfs.vfs_new()
    expect SimVfs.vfs_mount(vfs, malformed[0], SimVfs.tmpfs_new()).reason to be "bad_path"
    expect SimVfs.vfs_write_file(vfs, malformed[0], "x").reason to be "bad_path"
    expect SimVfs.vfs_lookup(vfs, malformed[0]).reason to be "bad_path"
end

test "tmpfs-vfs: path edge corpus matches independent host oracle"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set paths to [
        {raw: "/a/../../b", result: ""},
        {raw: "..", result: ""},
        {raw: "/..", result: ""},
        {raw: "//..", result: ""},
        {raw: "/a/../..", result: ""},
        {raw: "/a/b/../../..", result: ""},
        {raw: "/a/..", result: "/"},
        {raw: "a/..", result: "/"},
        {raw: "/a/b/..", result: "/a"},
        {raw: "/a/b/../..", result: "/"},
        {raw: "/a/companion/..", result: "/a"},
        {raw: "//a///b//", result: "/a/b"},
        {raw: "///", result: "/"},
        {raw: "//a//./b///../c////", result: "/a/c"},
        {raw: "/a/./b/../c", result: "/a/c"},
        {raw: "/foo/bar/../baz", result: "/foo/baz"}
    ]
    set pi to 0
    while pi < length(paths)
        set c to paths[pi]
        expect SimVfs.normalize_path(c.raw) to be c.result
        if c.result is "" then
            expect SimVfs.fs_write_file(fs, c.raw, "x", 420).reason to be "bad_path"
            expect SimVfs.fs_lookup(fs, c.raw).reason to be "bad_path"
            expect SimVfs.path_bytes_valid(bytes_from_text(c.raw)) to be yes
        end
        set pi to pi + 1
    end
    set name63 to ""
    set ni to 0
    while ni < 63
        set name63 to name63 + "a"
        set ni to ni + 1
    end
    set name64 to name63 + "a"
    expect length(bytes_from_text("/" + name63)) to be 64
    expect length(bytes_from_text("/" + name64)) to be 65
    expect SimVfs.normalize_path("/" + name63) to be "/" + name63
    expect SimVfs.fs_mkdir(fs, "/" + name63).ok to be yes
    expect SimVfs.fs_write_file(fs, "/" + name64, "x", 420).reason to be "path_too_long"
    expect SimVfs.fs_mkdir(fs, "/" + name64).reason to be "path_too_long"
    set name62 to text.slice(name63, 0, 62)
    set path255 to "/" + name63 + "/" + name63 + "/" + name63 + "/" + name62
    set path256 to path255 + "a"
    expect length(bytes_from_text(path255)) to be 255
    expect length(bytes_from_text(path256)) to be 256
    expect SimVfs.normalize_path(path255) to be path255
    expect SimVfs.normalize_path(path256) to be ""
    expect SimVfs.fs_write_file(fs, path256, "x", 420).reason to be "path_too_long"
end

test "tmpfs-vfs: host oracle UTF-8 boundary vectors reject overlong surrogates and truncation"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set malformed to [
        [47, 192, 175],
        [47, 193, 191],
        [47, 224, 128, 175],
        [47, 240, 128, 128, 175],
        [47, 237, 160, 128],
        [47, 244, 144, 128, 128],
        [47, 128],
        [47, 191],
        [47, 194],
        [47, 224, 160],
        [47, 240, 144, 128],
        [47, 111, 107, 226, 130],
        [47, 120, 240, 144, 128]
    ]
    set i to 0
    while i < length(malformed)
        set raw to malformed[i]
        expect SimVfs.path_bytes_valid(raw) to be no
        expect SimVfs.utf8_bytes_valid_any(raw) to be no
        expect SimVfs.fs_write_file(fs, raw, "x", 420).reason to be "bad_path"
        set i to i + 1
    end
    expect SimVfs.path_bytes_valid([47, 244, 143, 191, 189]) to be no
    expect SimVfs.path_bytes_valid([47, 237, 159, 191]) to be no
    expect SimVfs.path_bytes_valid([47, 240, 160, 128, 128]) to be yes
    expect SimVfs.path_bytes_valid([47, 237, 158, 163]) to be yes
end

test "tmpfs-vfs: raw invalid-UTF-8 byte payloads reject fail-closed and byte helpers round-trip exactly"
    import SimVfs
    set raw to [0, 1, 127, 255, 128, 191, 192, 175, 237, 160, 128, 244, 144, 128, 128]
    expect SimVfs.utf8_bytes_valid_any(raw) to be no
    expect SimVfs.path_bytes_valid(raw) to be no
    set sliced to SimVfs.byte_slice(raw, 0, length(raw))
    expect length(sliced) to be length(raw)
    set k to 0
    while k < length(raw)
        expect sliced[k] to be raw[k]
        set k to k + 1
    end
    set spliced to SimVfs.bytes_splice(raw, 1, [65, 66])
    expect length(spliced) to be length(raw)
    expect spliced[0] to be raw[0]
    expect spliced[1] to be 65
    expect spliced[2] to be 66
    expect spliced[3] to be raw[3]
    expect spliced[length(spliced) - 1] to be raw[length(raw) - 1]
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.fs_write_file(fs, "/raw.bin", raw, 420).reason to be "bad_data"
    set good_blocks to [{start: 0, data: "A"}]
    expect SimVfs.blocks_write(good_blocks, 1, raw) is nothing to be yes
    set payload to bytes_text([0, 1, 47, 127, 194, 128, 240, 159, 152, 128, 10, 13])
    set wr to SimVfs.fs_write_file(fs, "/bytes.bin", payload, 420)
    expect wr.ok to be yes
    set rd to SimVfs.fs_read_file(wr.fs, "/bytes.bin")
    expect rd.ok to be yes
    expect rd.data to be payload
    expect length(bytes_from_text(rd.data)) to be 12
end

test "tmpfs-vfs: multibyte name and path limits enforce byte boundaries exactly"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set units to ["\u00e9", "\u4e2d", bytes_text([240, 159, 152, 128])]
    set valid_counts to [31, 21, 15]
    set invalid_counts to [32, 22, 16]
    set ui to 0
    while ui < length(units)
        set u to units[ui]
        set good_name to ""
        set gi to 0
        while gi < valid_counts[ui]
            set good_name to good_name + u
            set gi to gi + 1
        end
        set bad_name to good_name + u
        set good_path to "/" + good_name
        expect length(bytes_from_text(good_path)) < 256 to be yes
        expect SimVfs.normalize_path(good_path) to be good_path
        set wr to SimVfs.fs_write_file(fs, good_path, "ok", 420)
        expect wr.ok to be yes
        set sf to wr.fs
        expect SimVfs.fs_read_file(sf, good_path).data to be "ok"
        expect SimVfs.fs_write_file(sf, "/" + bad_name, "x", 420).reason to be "path_too_long"
        expect SimVfs.fs_mkdir(sf, "/" + bad_name).reason to be "path_too_long"
        set ui to ui + 1
    end
    set seg to ""
    set si to 0
    while si < 31
        set seg to seg + "\u00e9"
        set si to si + 1
    end
    set ok255 to "/" + seg + "/" + seg + "/" + seg + "/" + seg + "/\u00e9"
    set bad256 to ok255 + "a"
    expect length(bytes_from_text(ok255)) to be 255
    expect length(bytes_from_text(bad256)) to be 256
    expect SimVfs.normalize_path(ok255) to be ok255
    expect SimVfs.normalize_path(bad256) to be ""
    set mk255 to SimVfs.fs_mkdir_p(fs, ok255)
    expect mk255.ok to be yes
    expect SimVfs.fs_mkdir_p(mk255.fs, bad256).reason to be "path_too_long"
    expect SimVfs.fs_write_file(mk255.fs, bad256 + "/x.txt", "x", 420).reason to be "path_too_long"
end

test "tmpfs-vfs: overflow-scale, negative-scale and signed-zero numerics are validated everywhere"
    import SimVfs
    set huge to 1e308
    set neg_huge to 0 - 1e308
    set over to 9007199254740992
    set neg_zero to 0 - 0.0
    expect SimVfs.is_finite_number(huge) to be yes
    expect SimVfs.is_finite_number(neg_huge) to be yes
    expect SimVfs.is_finite_number(over) to be yes
    expect SimVfs.is_finite_number(neg_zero) to be yes
    expect SimVfs.is_finite_number(nothing) to be no
    expect SimVfs.is_finite_number("inf") to be no
    expect SimVfs.is_whole_number(huge) to be no
    expect SimVfs.is_whole_number(neg_huge) to be no
    expect SimVfs.is_whole_number(over) to be no
    expect SimVfs.tmpfs_new_with(huge, 8) is nothing to be yes
    expect SimVfs.tmpfs_new_with(neg_huge, 8) is nothing to be yes
    expect SimVfs.tmpfs_new_with(8, huge) is nothing to be yes
    expect SimVfs.tmpfs_new_with(8, neg_huge) is nothing to be yes
    expect SimVfs.tmpfs_new_with(8, over) is nothing to be yes
    expect SimVfs.tmpfs_validate_limits(huge, 0, 0).reason to be "too_many_blocks"
    expect SimVfs.tmpfs_validate_limits(neg_huge, 0, 0).reason to be "too_many_blocks"
    expect SimVfs.tmpfs_validate_limits(0, huge, 0).reason to be "too_deep"
    expect SimVfs.tmpfs_validate_limits(0, neg_huge, 0).reason to be "too_deep"
    expect SimVfs.tmpfs_validate_limits(0, 0, huge).reason to be "too_many_radix"
    expect SimVfs.tmpfs_validate_limits(0, 0, neg_huge).reason to be "too_many_radix"
    expect SimVfs.tmpfs_validate_limits(neg_zero, neg_zero, neg_zero).ok to be yes
    expect SimVfs.new_fd_table(huge).limit to be 16
    expect SimVfs.new_fd_table(neg_huge).limit to be 16
    expect SimVfs.new_fd_table(over).limit to be 16
    expect SimVfs.new_fd_table(neg_zero).limit to be 16
    expect SimVfs.clamp_nonneg(huge) to be 0
    expect SimVfs.clamp_nonneg(neg_huge) to be 0
    expect SimVfs.clamp_nonneg(neg_zero) to be 0
    expect SimVfs.str_slice("abc", huge, 1) to be ""
    expect SimVfs.str_slice("abc", neg_huge, 1) to be ""
    expect SimVfs.str_slice("abc", 0, huge) to be ""
    expect SimVfs.str_slice("abc", 0, neg_huge) to be ""
    expect SimVfs.str_slice("abc", neg_zero, 1) to be "a"
    expect SimVfs.str_slice("abc", 0, neg_zero) to be ""
    expect length(SimVfs.byte_slice([1, 2, 3], huge, 1)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], neg_huge, 1)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 0, huge)) to be 0
    expect length(SimVfs.byte_slice([1, 2, 3], 0, neg_huge)) to be 0
    set bsz to SimVfs.byte_slice([1, 2, 3], neg_zero, 1)
    expect length(bsz) to be 1
    expect bsz[0] to be 1
    expect length(SimVfs.zero_bytes(huge)) to be 0
    expect length(SimVfs.zero_bytes(neg_huge)) to be 0
    expect length(SimVfs.zero_bytes(neg_zero)) to be 0
    expect length(SimVfs.bytes_splice([1, 2], huge, [9])) to be 0
    expect length(SimVfs.bytes_splice([1, 2], neg_huge, [9])) to be 0
    set spz to SimVfs.bytes_splice([1, 2], neg_zero, [9])
    expect length(spz) to be 2
    expect spz[0] to be 9
    expect spz[1] to be 2
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: huge}], 3) to be no
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: neg_huge}], 3) to be no
    expect SimVfs.blocks_valid([{start: 0, data: "abc", len: neg_zero}], 3) to be no
    expect SimVfs.blocks_valid([{start: neg_zero, data: "abc", len: 3}], 3) to be yes
    expect SimVfs.path_codepoint_allowed(huge) to be no
    expect SimVfs.path_codepoint_allowed(neg_huge) to be no
    expect SimVfs.path_codepoint_allowed(neg_zero) to be no
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.fs_write_file(fs, "/bad.txt", "x", huge).reason to be "bad_mode"
    expect SimVfs.fs_write_file(fs, "/bad.txt", "x", neg_huge).reason to be "bad_mode"
    expect SimVfs.fs_write_file(fs, "/bad.txt", "x", over).reason to be "bad_mode"
    set fsm to SimVfs.fs_write_file(fs, "/zero-mode.txt", "x", neg_zero)
    expect fsm.ok to be yes
    expect SimVfs.fs_mkdev(fs, "/bad-dev", "null", huge).reason to be "bad_mode"
    expect SimVfs.fs_mkdev(fs, "/bad-dev", "null", neg_huge).reason to be "bad_mode"
    expect SimVfs.fs_mkdev(fs, "/zero-dev", "null", neg_zero).ok to be yes
    set fs2 to SimVfs.fs_write_file(fs, "/f.txt", "abc", 420).fs
    expect SimVfs.fs_open(fs2, "/f.txt", huge).reason to be "bad_flags"
    expect SimVfs.fs_open(fs2, "/f.txt", neg_huge).reason to be "bad_flags"
    expect SimVfs.fs_open(fs2, "/f.txt", over).reason to be "bad_flags"
    expect SimVfs.flags_valid(neg_zero) to be yes
    set op to SimVfs.fs_open(fs2, "/f.txt", neg_zero)
    expect op.ok to be yes
    set fs2 to op.fs
    expect SimVfs.fs_read_fd(fs2, op.fd, huge).reason to be "bad_length"
    expect SimVfs.fs_read_fd(fs2, op.fd, neg_huge).reason to be "bad_length"
    expect SimVfs.fs_read_fd(fs2, op.fd, over).reason to be "bad_length"
    expect SimVfs.fs_read_fd(fs2, op.fd, neg_zero).ok to be yes
    set fd_huge to SimVfs.fs_read_fd(fs2, huge, 1)
    expect fd_huge.reason to be "bad_fd"
    expect SimVfs.fs_read_fd(fs2, neg_huge, 1).reason to be "bad_fd"
    expect SimVfs.fs_read_fd(fs2, over, 1).reason to be "bad_fd"
    expect SimVfs.fs_write_fd(fs2, huge, "x").reason to be "bad_fd"
    expect SimVfs.fs_close(fs2, neg_huge).reason to be "bad_fd"
    expect SimVfs.fs_close(fs2, over).reason to be "bad_fd"
    expect SimVfs.fs_seek(fs2, op.fd, huge).reason to be "bad_offset"
    expect SimVfs.fs_seek(fs2, op.fd, neg_huge).reason to be "bad_offset"
    expect SimVfs.fs_seek(fs2, op.fd, over).reason to be "bad_offset"
    set seekz to SimVfs.fs_seek(fs2, op.fd, neg_zero)
    expect seekz.ok to be yes
    expect seekz.offset to be 0
    expect SimVfs.fd_get(fs2.fds, huge).reason to be "bad_fd"
    expect SimVfs.fd_get(fs2.fds, neg_huge).reason to be "bad_fd"
    expect SimVfs.fd_get(fs2.fds, over).reason to be "bad_fd"
    expect SimVfs.fd_get(fs2.fds, neg_zero).ok to be yes
    expect SimVfs.fd_set_offset(fs2.fds, op.fd, huge).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs2.fds, op.fd, neg_huge).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs2.fds, op.fd, neg_zero).ok to be yes
    expect SimVfs.fd_close(fs2.fds, huge).reason to be "bad_fd"
    expect SimVfs.fd_close(fs2.fds, neg_huge).reason to be "bad_fd"
    set alloc_bad to SimVfs.fd_alloc(fs2.fds, "/x", huge)
    expect alloc_bad.reason to be "bad_flags"
    expect SimVfs.fd_alloc(fs2.fds, "/x", neg_huge).reason to be "bad_flags"
    expect SimVfs.fd_alloc(fs2.fds, "/x", neg_zero).ok to be yes
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount(vfs, "/mnt/n").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/n/f.txt", "abc").fs
    set vop to SimVfs.vfs_open(vfs, "/mnt/n/f.txt", 2)
    set vfs to vop.fs
    expect SimVfs.vfs_read_fd(vfs, vop.fd, huge).reason to be "bad_length"
    expect SimVfs.vfs_read_fd(vfs, vop.fd, neg_huge).reason to be "bad_length"
    expect SimVfs.vfs_seek(vfs, vop.fd, huge).reason to be "bad_offset"
    expect SimVfs.vfs_seek(vfs, vop.fd, neg_huge).reason to be "bad_offset"
    expect SimVfs.vfs_seek(vfs, vop.fd, neg_zero).ok to be yes
end

test "tmpfs-vfs: forged descriptor inodes must match linked inode semantics"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(1073741824, 32)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set mk to SimVfs.fs_mkdir(fs, "/d")
    expect mk.ok to be yes
    set fs to SimVfs.fs_write_file(mk.fs, "/d/b.txt", "xy", 420).fs
    set op to SimVfs.fs_open(fs, "/a.txt", 2)
    expect op.ok to be yes
    set base to op.fs
    expect SimVfs.fs_valid(base) to be yes
    set bad_list to []
    set bad to SimVfs.fs_echo(base)
    set table to bad.fds
    set slots to table.slots
    set ent to slots[op.fd]
    set ino to ent.inode
    set ino.mode to 511
    set ent.inode to ino
    set slots to SimVfs.list_set(slots, op.fd, ent)
    set table.slots to slots
    set bad.fds to table
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set table to bad.fds
    set slots to table.slots
    set ent to slots[op.fd]
    set ino to ent.inode
    set ino.blocks to [{start: 0, data: "abd"}]
    set ent.inode to ino
    set slots to SimVfs.list_set(slots, op.fd, ent)
    set table.slots to slots
    set bad.fds to table
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set table to bad.fds
    set slots to table.slots
    set ent to slots[op.fd]
    set ino to ent.inode
    set ino.size to 4
    set ent.inode to ino
    set slots to SimVfs.list_set(slots, op.fd, ent)
    set table.slots to slots
    set bad.fds to table
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set table to bad.fds
    set slots to table.slots
    set ent to slots[op.fd]
    set ino to ent.inode
    set ino.name to "b.txt"
    set ent.inode to ino
    set slots to SimVfs.list_set(slots, op.fd, ent)
    set table.slots to slots
    set bad.fds to table
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set table to bad.fds
    set slots to table.slots
    set ent to slots[op.fd]
    set ino to ent.inode
    set ino.kind to "dir"
    set ino.size to 0
    set ino.blocks to []
    set ino.children to []
    set ent.inode to ino
    set slots to SimVfs.list_set(slots, op.fd, ent)
    set table.slots to slots
    set bad.fds to table
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set dlk to SimVfs.fs_lookup(base, "/d")
    expect dlk.ok to be yes
    set dirino to SimVfs.inode_clone(dlk.inode)
    set dirino.children to []
    set dent to SimVfs.fd_entry_make(0, "/d", 0, 0, dirino, base.fs_id, "", no, "/d")
    expect dent is nothing to be no
    set table to bad.fds
    set slots to SimVfs.list_set(table.slots, 0, dent)
    set table.slots to slots
    set bad.fds to table
    set bad_list to push(bad_list, bad)
    set devfs to SimVfs.tmpfs_new()
    set devmk to SimVfs.fs_mkdev(devfs, "/dev0", "null", 438)
    expect devmk.ok to be yes
    set dop to SimVfs.fs_open(devmk.fs, "/dev0", 0)
    expect dop.ok to be yes
    set devbase to dop.fs
    expect SimVfs.fs_valid(devbase) to be yes
    set bad to SimVfs.fs_echo(devbase)
    set table to bad.fds
    set slots to table.slots
    set ent to slots[dop.fd]
    set ino to ent.inode
    set ino.target to "zero"
    set ent.inode to ino
    set slots to SimVfs.list_set(slots, dop.fd, ent)
    set table.slots to slots
    set bad.fds to table
    set bad_list to push(bad_list, bad)
    for each bad in bad_list
        expect SimVfs.fs_valid(bad) to be no
        expect SimVfs.fs_clone(bad) is nothing to be yes
        set echoed to SimVfs.fs_echo(bad)
        expect echoed.kind to be "invalid"
        expect echoed.name to be "invalid"
        expect echoed.root.id to be 0
        expect echoed.max_bytes to be 0
        set wres to SimVfs.fs_write_file(bad, "/new.txt", "x", 420)
        expect wres.ok to be no
        expect wres.reason to be "bad_fs"
        expect wres.fs.kind to be "invalid"
        expect wres.fs.root.id to be 0
    end
end

test "tmpfs-vfs: conflicting duplicate detached fd and external reference records are rejected"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(64, 16)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set op1 to SimVfs.fs_open(fs, "/a.txt", 2)
    expect op1.ok to be yes
    set fs to op1.fs
    set op2 to SimVfs.fs_open(fs, "/a.txt", 2)
    expect op2.ok to be yes
    set fs to op2.fs
    set fs to SimVfs.fs_unlink(fs, "/a.txt").fs
    expect SimVfs.fs_valid(fs) to be yes
    expect length(fs.external_refs) to be 1
    expect fs.external_refs[0].size to be 3
    set bad_fd to SimVfs.fs_echo(fs)
    set table to bad_fd.fds
    set slots to table.slots
    set ent to slots[op2.fd]
    set ino to ent.inode
    set ino.blocks to [{start: 0, data: "abd"}]
    set ent.inode to ino
    set slots to SimVfs.list_set(slots, op2.fd, ent)
    set table.slots to slots
    set bad_fd.fds to table
    expect SimVfs.fs_valid(bad_fd) to be no
    expect SimVfs.fs_clone(bad_fd) is nothing to be yes
    set echoed to SimVfs.fs_echo(bad_fd)
    expect echoed.kind to be "invalid"
    expect echoed.root.id to be 0
    set rres to SimVfs.fs_read_fd(bad_fd, op2.fd, 3)
    expect rres.ok to be no
    expect rres.reason to be "bad_fs"
    expect rres.fs.kind to be "invalid"
    expect rres.fs.root.id to be 0
    set bad_ext to SimVfs.fs_echo(fs)
    set ref0 to bad_ext.external_refs[0]
    set ref0.size to 4
    set bad_ext.external_refs to [ref0]
    expect SimVfs.fs_valid(bad_ext) to be no
    expect SimVfs.fs_clone(bad_ext) is nothing to be yes
    expect SimVfs.fs_echo(bad_ext).kind to be "invalid"
    set bad_dup_ext to SimVfs.fs_echo(fs)
    set ref0 to bad_dup_ext.external_refs[0]
    set dup_ref to {id: ref0.id, size: 4}
    set bad_dup_ext.external_refs to push(bad_dup_ext.external_refs, dup_ref)
    expect SimVfs.fs_valid(bad_dup_ext) to be no
    expect SimVfs.fs_clone(bad_dup_ext) is nothing to be yes
    expect SimVfs.fs_echo(bad_dup_ext).kind to be "invalid"
end

test "tmpfs-vfs: malformed semantic clone and echo inputs fail closed without leaking records"
    import SimVfs
    set base to SimVfs.tmpfs_new_with(1073741824, 32)
    set base to SimVfs.fs_write_file(base, "/a.txt", "abc", 420).fs
    expect SimVfs.fs_valid(base) to be yes
    set bad_list to []
    set bad to SimVfs.fs_echo(base)
    set r to bad.root
    set kids to r.children
    set f to kids[0]
    set f.name to "bad/name"
    set kids to SimVfs.list_set(kids, 0, f)
    set r.children to kids
    set bad.root to r
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set r to bad.root
    set kids to r.children
    set f to kids[0]
    set f.target to "not-allowed-for-file"
    set kids to SimVfs.list_set(kids, 0, f)
    set r.children to kids
    set bad.root to r
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set r to bad.root
    set kids to r.children
    set f to kids[0]
    set f.kind to "dir"
    set kids to SimVfs.list_set(kids, 0, f)
    set r.children to kids
    set bad.root to r
    set bad_list to push(bad_list, bad)
    set devfs to SimVfs.tmpfs_new()
    set devmk to SimVfs.fs_mkdev(devfs, "/dev0", "null", 438)
    expect devmk.ok to be yes
    set devbad to SimVfs.fs_echo(devmk.fs)
    set r to devbad.root
    set kids to r.children
    set f to kids[0]
    set f.target to "bad/target"
    set kids to SimVfs.list_set(kids, 0, f)
    set r.children to kids
    set devbad.root to r
    set bad_list to push(bad_list, devbad)
    set bad to SimVfs.fs_echo(base)
    set r to bad.root
    set kids to r.children
    set f to kids[0]
    set f.id to r.id
    set kids to SimVfs.list_set(kids, 0, f)
    set r.children to kids
    set bad.root to r
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set r to bad.root
    set kids to r.children
    set f to kids[0]
    set f.id to bad.next_inode
    set kids to SimVfs.list_set(kids, 0, f)
    set r.children to kids
    set bad.root to r
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set bad.bytes_used to bad.bytes_used + 1
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set bad.inodes_used to bad.inodes_used + 1
    set bad_list to push(bad_list, bad)
    set bad to SimVfs.fs_echo(base)
    set bad.external_ref_ok to yes
    set bad_list to push(bad_list, bad)
    for each bad in bad_list
        expect SimVfs.fs_valid(bad) to be no
        expect SimVfs.fs_clone(bad) is nothing to be yes
        set echoed to SimVfs.fs_echo(bad)
        expect echoed.kind to be "invalid"
        expect echoed.name to be "invalid"
        expect echoed.root.id to be 0
        expect echoed.max_bytes to be 0
        expect SimVfs.fs_read_file(bad, "/a.txt").reason to be "bad_fs"
        expect SimVfs.fs_list(bad, "/").reason to be "bad_fs"
        set w to SimVfs.fs_write_file(bad, "/b.txt", "x", 420)
        expect w.ok to be no
        expect w.reason to be "bad_fs"
        expect w.fs.kind to be "invalid"
        expect w.fs.root.id to be 0
    end
    set bad_acct to SimVfs.fs_echo(base)
    set bad_acct.bytes_used to bad_acct.bytes_used + 1
    set results to []
    set results to push(results, SimVfs.fs_write_file(bad_acct, "/b.txt", "x", 420))
    set results to push(results, SimVfs.fs_mkdir(bad_acct, "/d"))
    set results to push(results, SimVfs.fs_mkdir_p(bad_acct, "/p/q"))
    set results to push(results, SimVfs.fs_mkdev(bad_acct, "/dev0", "null", 438))
    set results to push(results, SimVfs.fs_unlink(bad_acct, "/a.txt"))
    set results to push(results, SimVfs.fs_open(bad_acct, "/a.txt", 0))
    set results to push(results, SimVfs.fs_close(bad_acct, 0))
    set results to push(results, SimVfs.fs_seek(bad_acct, 0, 0))
    for each res in results
        expect res.ok to be no
        expect res.reason to be "bad_fs"
        expect res.fs.kind to be "invalid"
        expect res.fs.root.id to be 0
        expect res.fs.max_bytes to be 0
    end
    expect SimVfs.fs_read_file(bad_acct, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_list(bad_acct, "/").reason to be "bad_fs"
    expect SimVfs.tmpfs_usage(bad_acct).reason to be "bad_fs"
end

test "tmpfs-vfs: block helpers enforce extent ordering overlap counts and aggregate budgets"
    import SimVfs
    set unsorted to [{start: 2, data: "cd"}, {start: 0, data: "ab"}]
    set overlap to [{start: 0, data: "abc"}, {start: 2, data: "de"}]
    set adjacent to [{start: 0, data: "ab"}, {start: 2, data: "cd"}]
    expect SimVfs.blocks_valid(unsorted, 4) to be no
    expect SimVfs.blocks_valid(overlap, 5) to be no
    expect SimVfs.blocks_valid(adjacent, 4) to be yes
    set unsorted_inode to {id: 2, kind: "file", name: "u", mode: 420, size: 4, data: "", blocks: unsorted, children: [], target: "", dev_expose: no, owner_id: 0}
    set overlap_inode to {id: 2, kind: "file", name: "o", mode: 420, size: 5, data: "", blocks: overlap, children: [], target: "", dev_expose: no, owner_id: 0}
    set adjacent_inode to {id: 2, kind: "file", name: "a", mode: 420, size: 4, data: "", blocks: adjacent, children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(unsorted_inode, 0, 2)) to be 0
    expect length(SimVfs.blocks_read_bytes(overlap_inode, 0, 3)) to be 0
    set adj_bytes to SimVfs.blocks_read_bytes(adjacent_inode, 0, 4)
    expect length(adj_bytes) to be 4
    expect adj_bytes[0] to be 97
    expect adj_bytes[3] to be 100
    expect SimVfs.blocks_write(unsorted, 0, bytes_from_text("X")) is nothing to be yes
    expect SimVfs.blocks_write(overlap, 0, bytes_from_text("X")) is nothing to be yes
    set many to []
    set mi to 0
    while mi < 257
        set many to push(many, {start: mi * 2, data: "a"})
        set mi to mi + 1
    end
    set many_inode to {id: 2, kind: "file", name: "m", mode: 420, size: 514, data: "", blocks: many, children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.blocks_valid(many, 514) to be no
    expect length(SimVfs.blocks_read_bytes(many_inode, 0, 1)) to be 0
    expect SimVfs.blocks_write(many, 0, bytes_from_text("X")) is nothing to be yes
    set chunk to "a"
    set ci to 0
    while ci < 21
        set chunk to chunk + chunk
        set ci to ci + 1
    end
    set two_mib to 2097152
    set over_blocks to []
    set oi to 0
    while oi < 5
        set over_blocks to push(over_blocks, {start: oi * two_mib, data: chunk})
        set oi to oi + 1
    end
    set over_inode to {id: 2, kind: "file", name: "h", mode: 420, size: 10485760, data: "", blocks: over_blocks, children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.blocks_valid(over_blocks, 10485760) to be no
    expect length(SimVfs.blocks_read_bytes(over_inode, 0, 1)) to be 0
    expect SimVfs.inode_clone(over_inode) is nothing to be yes
    set four_blocks to take(over_blocks, 4)
    expect SimVfs.blocks_valid(four_blocks, 8388608) to be yes
    expect SimVfs.blocks_write(four_blocks, 8388608, bytes_from_text("x")) is nothing to be yes
end

test "tmpfs-vfs: shared extent references enforce aggregate validation and clone budgets"
    import SimVfs
    set chunk to "a"
    set ci to 0
    while ci < 21
        set chunk to chunk + chunk
        set ci to ci + 1
    end
    set two_mib to 2097152
    set names to ["f0", "f1", "f2", "f3", "f4"]
    set files to []
    set i to 0
    while i < 5
        set f to {id: i + 2, kind: "file", name: names[i], mode: 420, size: two_mib, data: "", blocks: [{start: 0, data: chunk}], children: [], target: "", dev_expose: no, owner_id: 0}
        set files to push(files, f)
        set i to i + 1
    end
    set fs to SimVfs.tmpfs_new_with(1073741824, 32)
    set root to fs.root
    set root.children to files
    set fs.root to root
    set fs.next_inode to 7
    set fs.inodes_used to 6
    set fs.bytes_used to 10485760
    set fs.bytes_peak to 10485760
    expect SimVfs.fs_valid(fs) to be no
    expect SimVfs.inode_clone(fs.root) is nothing to be yes
    expect SimVfs.fs_clone(fs) is nothing to be yes
    set echoed to SimVfs.fs_echo(fs)
    expect echoed.kind to be "invalid"
    expect echoed.root.id to be 0
    set root4 to {id: 1, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: take(files, 4), target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(root4) is nothing to be no
    set c1 to SimVfs.tmpfs_new_with(1073741824, 32)
    set c1.fs_id to 1000000
    set c1root to c1.root
    set c1root.children to take(files, 3)
    set c1.root to c1root
    set c1.next_inode to 5
    set c1.inodes_used to 4
    set c1.bytes_used to 6291456
    set c1.bytes_peak to 6291456
    set c2 to SimVfs.tmpfs_new_with(1073741824, 32)
    set c2.fs_id to 1000001
    set c2root to c2.root
    set c2root.children to take(files, 3)
    set c2.root to c2root
    set c2.next_inode to 5
    set c2.inodes_used to 4
    set c2.bytes_used to 6291456
    set c2.bytes_peak to 6291456
    expect SimVfs.fs_valid(c1) to be yes
    expect SimVfs.fs_valid(c2) to be yes
    set parent to SimVfs.tmpfs_new_with(1073741824, 32)
    set parent.fs_id to 1000002
    set da to {id: 3, kind: "dir", name: "a", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set db to {id: 4, kind: "dir", name: "b", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set dm to {id: 2, kind: "dir", name: "mnt", mode: 493, size: 0, data: "", blocks: [], children: [da, db], target: "", dev_expose: no, owner_id: 0}
    set proot to {id: 1, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: [dm], target: "", dev_expose: no, owner_id: 0}
    set parent.root to proot
    set parent.mounts to [{path: "/mnt/a", fs: c1}, {path: "/mnt/b", fs: c2}]
    set parent.next_inode to 5
    set parent.inodes_used to 4
    set parent.bytes_used to 0
    set parent.bytes_peak to 0
    expect SimVfs.fs_valid(parent) to be no
    expect SimVfs.fs_clone(parent) is nothing to be yes
    set pecho to SimVfs.fs_echo(parent)
    expect pecho.kind to be "invalid"
    expect pecho.root.id to be 0
end

test "tmpfs-vfs: distinct duplicate sibling names fail tree validation"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "a", 420).fs
    set fs to SimVfs.fs_write_file(fs, "/b.txt", "b", 420).fs
    expect SimVfs.fs_valid(fs) to be yes
    set dup to SimVfs.fs_echo(fs)
    set dr to dup.root
    set dk to dr.children
    set aname to ""
    set i to 0
    while i < length(dk)
        if dk[i].name is "a.txt" then
            set aname to dk[i].name
        end
        set i to i + 1
    end
    expect aname to be "a.txt"
    set i to 0
    while i < length(dk)
        set ch to dk[i]
        if ch.name is "b.txt" then
            set ch.name to aname
        end
        set dk to SimVfs.list_set(dk, i, ch)
        set i to i + 1
    end
    set dr.children to dk
    set dup.root to dr
    expect SimVfs.fs_valid(dup) to be no
    expect SimVfs.fs_clone(dup) is nothing to be yes
    set dup_echo to SimVfs.fs_echo(dup)
    expect dup_echo.kind to be "invalid"
    expect dup_echo.root.id to be 0
    expect SimVfs.fs_read_file(dup, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_write_file(dup, "/c.txt", "x", 420).reason to be "bad_fs"
    expect SimVfs.fs_lookup(dup, "/b.txt").reason to be "bad_fs"
end

test "tmpfs-vfs: malformed device target and expose metadata in trees fail closed"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set mk to SimVfs.fs_mkdev(fs, "/devd", "uart", 438)
    expect mk.ok to be yes
    set devfs to mk.fs
    expect SimVfs.fs_valid(devfs) to be yes
    set long_target to ""
    set i to 0
    while i < 64
        set long_target to long_target + "a"
        set i to i + 1
    end
    set bad_targets to ["", "a/b", "a.b", "a b", "a:b", long_target]
    for each bad in bad_targets
        set badfs to SimVfs.fs_echo(devfs)
        set r to badfs.root
        set kids to r.children
        set d to kids[0]
        set d.target to bad
        set kids to SimVfs.list_set(kids, 0, d)
        set r.children to kids
        set badfs.root to r
        expect SimVfs.fs_valid(badfs) to be no
        expect SimVfs.fs_clone(badfs) is nothing to be yes
        expect SimVfs.fs_echo(badfs).kind to be "invalid"
        expect SimVfs.fs_read_file(badfs, "/devd").reason to be "bad_fs"
        expect SimVfs.fs_write_file(badfs, "/new.txt", "x", 420).reason to be "bad_fs"
        expect SimVfs.fs_unlink(badfs, "/devd").reason to be "bad_fs"
        expect SimVfs.fs_mkdev(badfs, "/devx", "null", 438).reason to be "bad_fs"
    end
    set bad_expose to SimVfs.fs_echo(devfs)
    set er to bad_expose.root
    set ek to er.children
    set ed to ek[0]
    set ed.dev_expose to 2
    set ek to SimVfs.list_set(ek, 0, ed)
    set er.children to ek
    set bad_expose.root to er
    expect SimVfs.fs_valid(bad_expose) to be no
    expect SimVfs.fs_clone(bad_expose) is nothing to be yes
    expect SimVfs.fs_echo(bad_expose).kind to be "invalid"
    expect SimVfs.fs_read_file(bad_expose, "/devd").reason to be "bad_fs"
    expect SimVfs.fs_mkdev(bad_expose, "/devx", "null", 438).reason to be "bad_fs"
    set filefs to SimVfs.fs_write_file(devfs, "/f.txt", "x", 420).fs
    expect SimVfs.fs_valid(filefs) to be yes
    set bad_file to SimVfs.fs_echo(filefs)
    set fr to bad_file.root
    set fk to fr.children
    set fi to 0
    while fi < length(fk)
        set fa to fk[fi]
        if fa.name is "f.txt" then
            set fa.target to "uart"
        end
        set fk to SimVfs.list_set(fk, fi, fa)
        set fi to fi + 1
    end
    set fr.children to fk
    set bad_file.root to fr
    expect SimVfs.fs_valid(bad_file) to be no
    expect SimVfs.fs_read_file(bad_file, "/f.txt").reason to be "bad_fs"
    expect SimVfs.fs_write_file(bad_file, "/f.txt", "y", 420).reason to be "bad_fs"
end

test "tmpfs-vfs: dotdot resolution validates intermediate directories and traversal permissions"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(1024, 32)
    set fs to SimVfs.fs_mkdir(fs, "/dir").fs
    set fs to SimVfs.fs_mkdir(fs, "/locked").fs
    set fs to SimVfs.fs_write_file(fs, "/secret", "top-secret", 420).fs
    set fs to SimVfs.fs_write_file(fs, "/regular-file", "payload", 420).fs
    set fs to SimVfs.fs_write_file(fs, "/locked/inside.txt", "inside", 420).fs
    set root to fs.root
    set kids to root.children
    set li to 0
    while li < length(kids)
        set kid to kids[li]
        if kid.name is "locked" then
            set kid.mode to 0
        end
        set kids to SimVfs.list_set(kids, li, kid)
        set li to li + 1
    end
    set root.children to kids
    set fs.root to root
    expect SimVfs.fs_valid(fs) to be yes
    expect SimVfs.fs_read_file(fs, "/regular-file/../secret").reason to be "not_dir"
    expect SimVfs.fs_read_file(fs, "/locked/../secret").reason to be "not_searchable"
    expect SimVfs.fs_read_file(fs, "/missing/../secret").reason to be "not_found"
    expect SimVfs.fs_lookup(fs, "/regular-file/../secret").reason to be "not_dir"
    expect SimVfs.fs_list(fs, "/locked/../").reason to be "not_searchable"
    expect SimVfs.fs_write_file(fs, "/regular-file/../escape.txt", "x", 420).reason to be "not_dir"
    expect SimVfs.fs_mkdir(fs, "/locked/../escape").reason to be "not_searchable"
    expect SimVfs.fs_unlink(fs, "/locked/../secret").reason to be "not_searchable"
    expect SimVfs.fs_open(fs, "/regular-file/../secret", 0).reason to be "not_dir"
    expect SimVfs.fs_read_file(fs, "/dir/../secret").data to be "top-secret"
    set created to SimVfs.fs_write_file(fs, "/dir/../created.txt", "new", 420)
    expect created.ok to be yes
    expect SimVfs.fs_read_file(created.fs, "/created.txt").data to be "new"
    set vfs to SimVfs.fs_mount(SimVfs.vfs_new(), "/mnt/lock", fs).fs
    expect SimVfs.fs_valid(vfs) to be yes
    expect SimVfs.vfs_read_file(vfs, "/mnt/lock/regular-file/../secret").reason to be "not_dir"
    expect SimVfs.vfs_read_file(vfs, "/mnt/lock/locked/../secret").reason to be "not_searchable"
    expect SimVfs.vfs_read_file(vfs, "/mnt/lock/missing/../secret").reason to be "not_found"
    expect SimVfs.vfs_lookup(vfs, "/mnt/lock/regular-file/../secret").reason to be "not_dir"
    expect SimVfs.vfs_write_file(vfs, "/mnt/lock/locked/../escape.txt", "x").reason to be "not_searchable"
    expect SimVfs.vfs_unlink(vfs, "/mnt/lock/locked/../secret").reason to be "not_searchable"
    expect SimVfs.vfs_mkdir(vfs, "/mnt/lock/locked/../escape").reason to be "not_searchable"
    expect SimVfs.vfs_open(vfs, "/mnt/lock/regular-file/../secret", 0).reason to be "not_dir"
    set v2 to SimVfs.vfs_new()
    set v2 to SimVfs.tmpfs_mount_with(v2, "/mnt/a", 1024, 16).fs
    set v2 to SimVfs.vfs_mkdir(v2, "/mnt/a/dir").fs
    set v2 to SimVfs.vfs_write_file(v2, "/mnt/a/file.txt", "inside").fs
    expect SimVfs.vfs_read_file(v2, "/mnt/a/dir/../file.txt").data to be "inside"
    expect SimVfs.vfs_read_file(v2, "/mnt/a/file.txt/../file.txt").reason to be "not_dir"
    expect SimVfs.vfs_read_file(v2, "/mnt/a/missing/../file.txt").reason to be "not_found"
    expect SimVfs.vfs_read_file(v2, "/mnt/a/../file.txt").reason to be "bad_path"
    expect SimVfs.vfs_read_file(v2, "/mnt/a/dir/../..").reason to be "bad_path"
    expect SimVfs.vfs_lookup(v2, "/mnt/a/dir/..").inode.kind to be "dir"
    expect SimVfs.fs_valid(v2) to be yes
end

test "tmpfs-vfs: raw byte helpers validate every chunk byte and expose explicit error contracts"
    import SimVfs
    set ok_str to SimVfs.str_slice_checked("abcdef", 2, 3)
    expect ok_str.ok to be yes
    expect ok_str.data to be "cde"
    expect ok_str.reason to be "ok"
    set empty_str to SimVfs.str_slice_checked("abc", 0, 0)
    expect empty_str.ok to be yes
    expect empty_str.data to be ""
    expect empty_str.reason to be "empty"
    expect SimVfs.str_slice_checked(nothing, 0, 1).reason to be "bad_text"
    expect SimVfs.str_slice_checked("abc", 1.5, 1).reason to be "bad_args"
    expect SimVfs.str_slice_checked("abc", 5, 1).reason to be "out_of_range"
    expect SimVfs.str_slice_checked("éx", 1, 1).reason to be "bad_utf8"
    expect SimVfs.str_slice_checked("éx", 0, 1).reason to be "bad_utf8"
    expect SimVfs.str_slice_checked("éx", 0, 2).data to be "é"
    set ok_bytes to SimVfs.byte_slice_checked([1, 2, 3], 1, 2)
    expect ok_bytes.ok to be yes
    expect ok_bytes.data[0] to be 2
    expect ok_bytes.data[1] to be 3
    expect SimVfs.byte_slice_checked([1, 300], 0, 2).reason to be "bad_byte"
    expect SimVfs.byte_slice_checked([1, "x"], 0, 2).reason to be "bad_byte"
    expect SimVfs.byte_slice_checked([1, 2], 5, 1).reason to be "out_of_range"
    expect SimVfs.byte_slice_checked("abc", 0, 1).reason to be "bad_bytes"
    expect SimVfs.byte_slice_chunked_checked([1, "x"], 0, 2).reason to be "bad_byte"
    expect SimVfs.byte_slice_chunked_checked([1, nothing], 0, 2).reason to be "bad_byte"
    expect SimVfs.byte_slice_chunked_checked([1, 1.5], 0, 2).reason to be "bad_byte"
    expect SimVfs.byte_slice_chunked_checked([1, 300], 0, 2).reason to be "bad_byte"
    expect SimVfs.byte_slice_chunked_checked([1, -1], 0, 2).reason to be "bad_byte"
    set ok_chunk to SimVfs.byte_slice_chunked_checked([1, 2, 3, 4], 1, 2)
    expect ok_chunk.ok to be yes
    expect ok_chunk.data[0] to be 2
    expect ok_chunk.data[1] to be 3
    expect SimVfs.byte_slice_chunked_checked([1, 2, 3], 0, 0).ok to be yes
    expect SimVfs.byte_slice_chunked_checked([1, 2, 3], 0, 0).reason to be "empty"
    expect SimVfs.byte_slice_chunked_checked([1, 2, 3], 0, 4).reason to be "out_of_range"
    expect SimVfs.byte_slice_chunked_checked([1, 2, 3], 1.5, 1).reason to be "bad_args"
    expect length(SimVfs.byte_slice_chunked([1, 300], 0, 2)) to be 0
    set bad_inode to {id: 2, kind: "file", name: "bad", mode: 420, size: 1, data: "", blocks: [{start: 0, data: 123}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(bad_inode, 0, 1)) to be 0
    expect SimVfs.blocks_valid([{start: 0, data: 123}], 1) to be no
    expect SimVfs.blocks_valid([{start: 0, data: "A", len: 2}], 1) to be no
    expect SimVfs.blocks_valid([{start: 1, data: "A"}, {start: 0, data: "B"}], 2) to be no
end

test "tmpfs-vfs: adversarial numerics Unicode boundaries and chunk-crossing byte caps"
    import SimVfs
    expect SimVfs.is_finite_number(yes) to be no
    expect SimVfs.is_finite_number(no) to be no
    expect SimVfs.is_finite_number(nothing) to be no
    expect SimVfs.is_finite_number("nan") to be no
    expect SimVfs.is_finite_number({value: 1}) to be no
    expect SimVfs.is_finite_number([1]) to be no
    expect SimVfs.is_whole_number(yes) to be no
    expect SimVfs.is_whole_number(no) to be no
    expect SimVfs.is_whole_number({value: 1}) to be no
    expect SimVfs.tmpfs_new_with(yes, 8) is nothing to be yes
    expect SimVfs.tmpfs_new_with(no, 8) is nothing to be yes
    expect SimVfs.tmpfs_new_with({value: 8}, 8) is nothing to be yes
    expect SimVfs.tmpfs_new_with([8], 8) is nothing to be yes
    expect SimVfs.tmpfs_new_with("8", 8) is nothing to be yes
    expect SimVfs.tmpfs_new_with(8, yes) is nothing to be yes
    expect SimVfs.tmpfs_new_with(8, {value: 8}) is nothing to be yes
    expect SimVfs.tmpfs_validate_limits(yes, 0, 0).reason to be "too_many_blocks"
    expect SimVfs.tmpfs_validate_limits(0, no, 0).reason to be "too_deep"
    expect SimVfs.tmpfs_validate_limits(0, 0, [1]).reason to be "too_many_radix"
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.fs_write_file(fs, "/bad", "x", yes).reason to be "bad_mode"
    expect SimVfs.fs_write_file(fs, "/bad", "x", no).reason to be "bad_mode"
    expect SimVfs.fs_write_file(fs, "/bad", "x", {mode: 420}).reason to be "bad_mode"
    expect SimVfs.fs_write_file(fs, "/bad", "x", [420]).reason to be "bad_mode"
    expect SimVfs.fs_mkdev(fs, "/bad-dev", "null", yes).reason to be "bad_mode"
    set fs to SimVfs.fs_write_file(fs, "/n.txt", "abc", 420).fs
    set op to SimVfs.fs_open(fs, "/n.txt", 2)
    set fs to op.fs
    expect SimVfs.fd_set_offset(fs.fds, op.fd, yes).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs.fds, op.fd, no).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs.fds, op.fd, {offset: 1}).reason to be "bad_offset"
    expect SimVfs.fd_set_offset(fs.fds, op.fd, [1]).reason to be "bad_offset"
    expect SimVfs.fd_get(fs.fds, yes).reason to be "bad_fd"
    expect SimVfs.fd_get(fs.fds, {fd: 0}).reason to be "bad_fd"
    expect SimVfs.fs_seek(fs, op.fd, yes).reason to be "bad_offset"
    expect SimVfs.fs_seek(fs, op.fd, {offset: 1}).reason to be "bad_offset"
    expect SimVfs.fs_read_fd(fs, op.fd, yes).reason to be "bad_length"
    expect SimVfs.fs_read_fd(fs, op.fd, [1]).reason to be "bad_length"
    set name63 to ""
    set ni to 0
    while ni < 63
        set name63 to name63 + "a"
        set ni to ni + 1
    end
    set name64 to name63 + "a"
    expect SimVfs.fs_mkdir(fs, "/" + name63).ok to be yes
    expect SimVfs.fs_mkdir(fs, "/" + name64).reason to be "path_too_long"
    set name62 to text.slice(name63, 0, 62)
    set path255 to "/" + name63 + "/" + name63 + "/" + name63 + "/" + name62
    set path256 to path255 + "a"
    expect length(bytes_from_text(path255)) to be 255
    expect length(bytes_from_text(path256)) to be 256
    expect SimVfs.normalize_path(path255) to be path255
    expect SimVfs.normalize_path(path256) to be ""
    expect SimVfs.path_bytes_valid([47, 240, 159, 152, 128]) to be yes
    expect SimVfs.path_bytes_valid(bytes_from_text("/😀")) to be yes
    expect SimVfs.normalize_path("/😀") to be "/😀"
    expect SimVfs.path_bytes_valid([47, 97, 194, 133]) to be no
    expect SimVfs.path_bytes_valid([47, 97, 226, 128, 174]) to be no
    expect SimVfs.path_bytes_valid([47, 97, 226, 128, 140]) to be no
    expect SimVfs.path_bytes_valid([47, 192, 175, 97]) to be no
    expect SimVfs.path_bytes_valid([47, 237, 160, 128]) to be no
    set block16 to "a"
    set bi to 0
    while bi < 14
        set block16 to block16 + block16
        set bi to bi + 1
    end
    expect length(block16) to be 16384
    set crossing to text.slice(block16, 0, 16383) + "😀" + "b"
    expect length(crossing) to be 16385
    expect length(bytes_from_text(crossing)) to be 16388
    expect SimVfs.utf8_byte_len_capped(crossing, 16388) to be 16388
    expect SimVfs.utf8_byte_len_capped(crossing, 16387) to be 16388
    expect SimVfs.utf8_byte_len_capped(crossing, 16384) to be 16385
    set at_boundary to block16 + "😀"
    expect length(at_boundary) to be 16385
    expect length(bytes_from_text(at_boundary)) to be 16388
    expect SimVfs.utf8_byte_len_capped(at_boundary, 16388) to be 16388
    expect SimVfs.utf8_byte_len_capped(at_boundary, 16383) to be 16384
    expect SimVfs.str_slice_checked(crossing, 16383, 4).data to be "😀"
end

test "tmpfs-vfs: mount boundaries reject duplicate overlapping cyclic and malformed child mounts"
    import SimVfs
    set base to SimVfs.vfs_new()
    set base to SimVfs.vfs_mkdir_p(base, "/mnt/a/b").fs
    set f1 to SimVfs.tmpfs_new()
    set f2 to SimVfs.tmpfs_new()
    set dupv to SimVfs.fs_echo(base)
    set dupv.mounts to [{path: "/mnt/a", fs: f1}, {path: "/mnt/a", fs: f2}]
    expect SimVfs.fs_valid(dupv) to be no
    expect SimVfs.vfs_mount_boundary(dupv, "/mnt/a").ok to be no
    expect SimVfs.vfs_lookup(dupv, "/mnt/a/x").reason to be "bad_fs"
    set overlapv to SimVfs.fs_echo(base)
    set overlapv.mounts to [{path: "/mnt/a", fs: f1}, {path: "/mnt/a/b", fs: f2}]
    expect SimVfs.fs_valid(overlapv) to be no
    expect SimVfs.vfs_mount_boundary(overlapv, "/mnt/a/b").ok to be no
    set cyc1 to SimVfs.tmpfs_new()
    set cyc1 to SimVfs.fs_mkdir_p(cyc1, "/mnt/c").fs
    set cyc1.mounts to [{path: "/mnt/c", fs: cyc1}]
    expect SimVfs.fs_valid(cyc1) to be no
    expect SimVfs.vfs_mount_boundary(cyc1, "/mnt/c").ok to be no
    expect SimVfs.vfs_lookup_norm_raw(cyc1, "/mnt/c/a").reason to be "bad_fs"
    set malformed_child to SimVfs.tmpfs_new()
    set malformed_child_root to malformed_child.root
    set malformed_child_root.kind to "mystery"
    set malformed_child.root to malformed_child_root
    set malformed_v to SimVfs.fs_echo(base)
    set malformed_v.mounts to [{path: "/mnt/a", fs: malformed_child}]
    expect SimVfs.fs_valid(malformed_v) to be no
    expect SimVfs.vfs_mount_boundary(malformed_v, "/mnt/a").ok to be no
    expect SimVfs.vfs_lookup(malformed_v, "/mnt/a/x").reason to be "bad_fs"
    set missing_fs_v to SimVfs.fs_echo(base)
    set missing_fs_v.mounts to [{path: "/mnt/a"}]
    expect SimVfs.vfs_mount_boundary(missing_fs_v, "/mnt/a").ok to be no
    expect SimVfs.vfs_lookup_norm_raw(base, nothing).reason to be "bad_path"
    expect SimVfs.vfs_lookup_norm_raw(base, "mnt/a").reason to be "bad_path"
    expect SimVfs.vfs_lookup_norm_raw(base, "/mnt//a").reason to be "bad_path"
    expect SimVfs.vfs_lookup_norm_raw(base, "/mnt/a/../a").reason to be "bad_path"
    expect SimVfs.vfs_lookup_norm_raw(base, bytes_text([47, 109, 110, 116, 0, 97])).reason to be "bad_path"
    expect SimVfs.vfs_lookup_norm_raw(base, bytes_text([47, 109, 110, 116, 10, 97])).reason to be "bad_path"
    set rv to SimVfs.vfs_new()
    set rv to SimVfs.tmpfs_mount(rv, "/mnt/a").fs
    set rv to SimVfs.vfs_write_file(rv, "/mnt/a/old.txt", "old").fs
    set remounted to SimVfs.tmpfs_mount(rv, "/mnt/a")
    expect remounted.ok to be yes
    set rv to remounted.fs
    set same_count to 0
    for each rm in rv.mounts
        if rm.path is "/mnt/a" then
            set same_count to same_count + 1
        end
    end
    expect same_count to be 1
    expect SimVfs.fs_valid(rv) to be yes
    expect SimVfs.vfs_read_file(rv, "/mnt/a/old.txt").ok to be no
    expect SimVfs.vfs_mount_boundary(rv, "/mnt/a").matched to be yes
end

test "tmpfs-vfs: slice helpers validate boundaries and payloads before empty fast paths"
    import SimVfs
    expect SimVfs.str_slice_checked("abc", 3, 0).ok to be yes
    expect SimVfs.str_slice_checked("abc", 3, 0).reason to be "empty"
    expect SimVfs.str_slice_checked("abc", 4, 0).ok to be no
    expect SimVfs.str_slice_checked("abc", 4, 0).reason to be "out_of_range"
    expect SimVfs.str_slice_checked("éx", 1, 0).ok to be no
    expect SimVfs.str_slice_checked("éx", 1, 0).reason to be "bad_utf8"
    expect SimVfs.byte_slice_checked([1, 2], 2, 0).ok to be yes
    expect SimVfs.byte_slice_checked([1, 2], 2, 0).reason to be "empty"
    expect SimVfs.byte_slice_checked([1, 2], 3, 0).ok to be no
    expect SimVfs.byte_slice_checked([1, 2], 3, 0).reason to be "out_of_range"
    expect SimVfs.byte_slice_checked([1, 300], 0, 0).ok to be no
    expect SimVfs.byte_slice_checked([1, 300], 0, 0).reason to be "bad_byte"
    expect SimVfs.byte_slice_checked([1, "x"], 0, 0).ok to be no
    expect SimVfs.byte_slice_checked([1, "x"], 0, 0).reason to be "bad_byte"
    expect SimVfs.byte_slice_checked([1, nothing], 0, 0).reason to be "bad_byte"
    expect SimVfs.byte_slice_checked([1, -1], 0, 0).reason to be "bad_byte"
    expect SimVfs.byte_slice_chunked_checked([1, 2], 2, 0).ok to be yes
    expect SimVfs.byte_slice_chunked_checked([1, 2], 3, 0).reason to be "out_of_range"
    expect SimVfs.byte_slice_chunked_checked([1, 300], 0, 0).reason to be "bad_byte"
    expect SimVfs.byte_slice_chunked_checked([1, "x"], 0, 0).reason to be "bad_byte"
end

test "tmpfs-vfs: extent_clone enforces whole starts and file-size end bounds"
    import SimVfs
    set max_file to 1073741824
    expect SimVfs.extent_clone({start: 0, data: "a"}).len to be 1
    expect SimVfs.extent_clone({start: 0, data: "a", len: 1}).len to be 1
    expect SimVfs.extent_clone({start: -1, data: "a"}) is nothing to be yes
    expect SimVfs.extent_clone({start: 1.5, data: "a"}) is nothing to be yes
    expect SimVfs.extent_clone({start: max_file + 1, data: "a"}) is nothing to be yes
    expect SimVfs.extent_clone({start: max_file, data: "a"}) is nothing to be yes
    expect SimVfs.extent_clone({start: max_file - 1, data: "ab"}) is nothing to be yes
    expect SimVfs.extent_clone({start: max_file - 1, data: "a"}).start to be max_file - 1
    expect SimVfs.extent_clone({start: 0, data: "a", len: 2}) is nothing to be yes
    expect SimVfs.extent_clone({start: 0, data: 123}) is nothing to be yes
end

test "tmpfs-vfs: inode_clone_depth enforces exact root directory and sentinel invariants"
    import SimVfs
    set root_dir to {id: 1, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(root_dir) is nothing to be no
    expect SimVfs.inode_clone_depth(root_dir, 0) is nothing to be no
    set other_dir to {id: 1, kind: "dir", name: "other", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone_depth(other_dir, 0) is nothing to be yes
    expect SimVfs.inode_clone(other_dir) is nothing to be no
    set other_file to {id: 1, kind: "file", name: "other", mode: 420, size: 1, data: "", blocks: [{start: 0, data: "a"}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone_depth(other_file, 0) is nothing to be yes
    expect SimVfs.inode_clone(other_file) is nothing to be no
    set slash_file to {id: 1, kind: "file", name: "/", mode: 420, size: 1, data: "", blocks: [{start: 0, data: "a"}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone_depth(slash_file, 0) is nothing to be yes
    set other_dev to {id: 1, kind: "dev", name: "other", mode: 420, size: 0, data: "", blocks: [], children: [], target: "null", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone_depth(other_dev, 0) is nothing to be yes
    set slash_child to {id: 2, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set nested_root to {id: 1, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: [slash_child], target: "", dev_expose: no, owner_id: 0}
    expect SimVfs.inode_clone(nested_root) is nothing to be yes
    set valid_root_child to {id: 2, kind: "dir", name: "child", mode: 493, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    set valid_nested_root to {id: 1, kind: "dir", name: "/", mode: 493, size: 0, data: "", blocks: [], children: [valid_root_child], target: "", dev_expose: no, owner_id: 0}
    set cloned to SimVfs.inode_clone(valid_nested_root)
    expect cloned is nothing to be no
    expect cloned.children[0].name to be "child"
end

test "tmpfs-vfs: transient over-depth normalization succeeds while final depth stays bounded"
    import SimVfs
    set deep to "/"
    set di to 0
    while di < 40
        set deep to deep + "a/"
        set di to di + 1
    end
    set di to 0
    while di < 39
        set deep to deep + "../"
        set di to di + 1
    end
    expect SimVfs.normalize_path(deep) to be "/a"
    set ok_path to ""
    set di to 0
    while di < 32
        set ok_path to ok_path + "/a"
        set di to di + 1
    end
    expect SimVfs.normalize_path(ok_path) to be ok_path
    set over_path to ok_path + "/a"
    expect SimVfs.normalize_path(over_path) to be ""
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.fs_write_file(fs, over_path, "x", 420).reason to be "path_too_long"
end

test "tmpfs-vfs: blocks_edit_check rejects out-of-range and overflowing extents"
    import SimVfs
    set max_file to 1073741824
    expect SimVfs.blocks_edit_check([{start: -1, data: "a"}], 0, 1).ok to be no
    expect SimVfs.blocks_edit_check([{start: -1, data: "a"}], 0, 1).reason to be "bad_fs"
    expect SimVfs.blocks_edit_check([{start: max_file + 1, data: "a"}], 0, 1).reason to be "bad_fs"
    expect SimVfs.blocks_edit_check([{start: max_file, data: "a"}], 0, 1).reason to be "bad_fs"
    expect SimVfs.blocks_edit_check([{start: max_file - 1, data: "ab"}], 0, 1).reason to be "bad_fs"
    expect SimVfs.blocks_edit_check([{start: 9007199254740991, data: "a"}], 0, 1).reason to be "bad_fs"
    expect SimVfs.blocks_edit_check([{start: max_file - 1, data: "a"}], max_file - 1, 1).ok to be yes
    expect SimVfs.blocks_edit_check([{start: 0, data: "a"}], max_file, 0).ok to be yes
end

test "tmpfs-vfs: filesystem ids are allocated via CSPRNG in range without collisions"
    import SimVfs
    set ids to []
    set fi to 0
    while fi < 128
        set fs to SimVfs.tmpfs_new()
        expect SimVfs.fs_valid(fs) to be yes
        expect fs.fs_id >= 1 to be yes
        expect fs.fs_id <= 9007199254740991 to be yes
        set ids to push(ids, fs.fs_id)
        set fi to fi + 1
    end
    set sorted_ids to sort(ids)
    set fi to 1
    while fi < length(sorted_ids)
        expect sorted_ids[fi] is not sorted_ids[fi - 1] to be yes
        set fi to fi + 1
    end
    expect length(sorted_ids) to be 128
end

test "tmpfs-vfs: detached update enforces root lineage quotas and open orphan references"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 64, 16).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/keep.txt", "abc").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/gone.txt", "abcd").fs
    set op to SimVfs.vfs_open(vfs, "/mnt/a/gone.txt", 2)
    expect op.ok to be yes
    set vfs to op.fs
    set rm to SimVfs.vfs_unlink(vfs, "/mnt/a/gone.txt")
    expect rm.ok to be yes
    set vfs to rm.fs
    set rep to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 64, 16)
    expect rep.ok to be yes
    set vfs to rep.fs
    expect length(vfs.detached) to be 1
    set det to vfs.detached[0]
    set detid to det.fs_id
    expect length(det.external_refs) to be 1
    expect det.external_refs[0].size to be 4
    set fake to SimVfs.tmpfs_new_with(64, 16)
    set fake.fs_id to detid
    set fake.next_inode to det.next_inode
    expect SimVfs.fs_valid(fake) to be yes
    set bad_root to SimVfs.vfs_update_detached_fs(vfs, detid, fake)
    expect bad_root.ok to be no
    expect bad_root.reason to be "bad_fs"
    expect SimVfs.fs_valid(bad_root.fs) to be yes
    set inflated to SimVfs.fs_echo(det)
    set inflated.max_bytes to 128
    expect SimVfs.fs_valid(inflated) to be yes
    expect SimVfs.vfs_update_detached_fs(vfs, detid, inflated).reason to be "bad_fs"
    set renamed to SimVfs.fs_echo(det)
    set renamed.next_inode to det.next_inode + 1
    expect SimVfs.fs_valid(renamed) to be yes
    expect SimVfs.vfs_update_detached_fs(vfs, detid, renamed).reason to be "bad_fs"
    set dropped to SimVfs.fs_echo(det)
    set dropped.external_refs to []
    set dropped.external_ref_ok to no
    set dropped.bytes_used to 3
    set dropped.bytes_peak to 3
    set dropped.inodes_used to 2
    expect SimVfs.fs_valid(dropped) to be yes
    expect SimVfs.vfs_update_detached_fs(vfs, detid, dropped).reason to be "bad_fs"
    set closed to SimVfs.vfs_close(vfs, op.fd)
    expect closed.ok to be yes
    expect SimVfs.fs_valid(closed.fs) to be yes
end


test "tmpfs-vfs: adversarial post-NUL padding and foreign filesystem records fail closed"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set fs to SimVfs.fs_write_file(fs, "/b.txt", "xyz", 420).fs
    expect SimVfs.fs_valid(fs) to be yes
    // A post-NUL byte payload must never be accepted as a valid padded name.
    set padded to SimVfs.fs_echo(fs)
    set pr to padded.root
    set pk to pr.children
    set pf to pk[0]
    set pf.name to bytes_text([97, 46, 116, 120, 116, 0, 88])
    set pk to SimVfs.list_set(pk, 0, pf)
    set pr.children to pk
    set padded.root to pr
    expect SimVfs.fs_valid(padded) to be no
    expect SimVfs.fs_clone(padded) is nothing to be yes
    expect SimVfs.fs_lookup(padded, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_write_file(padded, "/c.txt", "q", 420).reason to be "bad_fs"
    expect SimVfs.fs_read_file(padded, "/a.txt").reason to be "bad_fs"
    expect SimVfs.tmpfs_usage(padded).reason to be "bad_fs"
    // Duplicate sibling names differing only in bytes after NUL fail closed.
    set dup to SimVfs.fs_echo(fs)
    set dr to dup.root
    set dk to dr.children
    set d1 to dk[0]
    set d2 to dk[1]
    set d2.name to bytes_text([97, 46, 116, 120, 116, 0, 89])
    set dk to SimVfs.list_set(dk, 1, d2)
    set dr.children to dk
    set dup.root to dr
    expect SimVfs.fs_valid(dup) to be no
    expect SimVfs.fs_clone(dup) is nothing to be yes
    // Replaying the root/accounting of a foreign filesystem record is rejected.
    set other to SimVfs.tmpfs_new()
    set other to SimVfs.fs_write_file(other, "/a.txt", "zz", 420).fs
    set foreign to SimVfs.fs_echo(fs)
    set foreign.root to other.root
    expect SimVfs.fs_valid(foreign) to be no
    expect SimVfs.fs_clone(foreign) is nothing to be yes
    expect SimVfs.fs_read_file(foreign, "/a.txt").reason to be "bad_fs"
    // A valid filesystem remains usable after all rejected mutations.
    expect SimVfs.fs_read_file(fs, "/a.txt").data to be "abc"
    expect SimVfs.fs_valid(fs) to be yes
end

test "tmpfs-vfs: exported helpers reject nil scalar malformed and negative-depth inputs"
    import SimVfs
    expect SimVfs.inode_is_dir(nothing) to be no
    expect SimVfs.inode_is_dir(7) to be no
    expect SimVfs.inode_is_dir([]) to be no
    expect SimVfs.inode_is_dir({}) to be no
    expect SimVfs.inode_is_dir({kind: 7}) to be no
    expect SimVfs.inode_is_dir({kind: "dir"}) to be yes
    expect SimVfs.inode_is_file(nothing) to be no
    expect SimVfs.inode_is_file(7) to be no
    expect SimVfs.inode_is_file({}) to be no
    expect SimVfs.inode_is_file({kind: 7}) to be no
    expect SimVfs.inode_is_file({kind: "file"}) to be yes
    expect SimVfs.inode_is_dev(nothing) to be no
    expect SimVfs.inode_is_dev(7) to be no
    expect SimVfs.inode_is_dev({}) to be no
    expect SimVfs.inode_is_dev({kind: 7}) to be no
    expect SimVfs.inode_is_dev({kind: "dev"}) to be yes
    set fs to SimVfs.tmpfs_new()
    expect SimVfs.fs_root(nothing) is nothing to be yes
    expect SimVfs.fs_root(7) is nothing to be yes
    expect SimVfs.fs_root("fs") is nothing to be yes
    expect SimVfs.fs_root({}) is nothing to be yes
    expect SimVfs.fs_root({root: 7}) is nothing to be yes
    expect SimVfs.fs_root(fs) is nothing to be no
    expect SimVfs.fs_root(fs).kind to be "dir"
    expect SimVfs.fs_valid_depth(nothing, 0) to be no
    expect SimVfs.fs_valid_depth(7, 0) to be no
    expect SimVfs.fs_valid_depth(fs, nothing) to be no
    expect SimVfs.fs_valid_depth(fs, "0") to be no
    expect SimVfs.fs_valid_depth(fs, 1.5) to be no
    expect SimVfs.fs_valid_depth(fs, -1) to be no
    expect SimVfs.fs_valid_depth(fs, -100) to be no
    expect SimVfs.fs_valid_depth(fs, 0) to be yes
    expect SimVfs.fs_valid_depth(fs, 8) to be yes
    expect SimVfs.fs_valid_depth(fs, 9) to be no
    set mount to {path: "/mnt/m", fs: fs}
    expect SimVfs.valid_mount_depth(nothing, 0) to be no
    expect SimVfs.valid_mount_depth(mount, nothing) to be no
    expect SimVfs.valid_mount_depth(mount, "0") to be no
    expect SimVfs.valid_mount_depth(mount, -1) to be no
    expect SimVfs.valid_mount_depth(mount, -100) to be no
    expect SimVfs.valid_mount_depth(mount, 0) to be yes
    expect SimVfs.valid_mount_depth(mount, 7) to be yes
    expect SimVfs.valid_mount_depth(mount, 8) to be no
    expect SimVfs.valid_mount_depth(mount, 9) to be no
    set badfs to SimVfs.fs_echo(fs)
    set badfs.fs_id to 0
    expect SimVfs.fs_root(badfs) is nothing to be yes
    expect SimVfs.open_ref_has_id(nothing, 1) to be no
    expect SimVfs.open_ref_has_id(7, 1) to be no
    expect SimVfs.open_ref_has_id("refs", 1) to be no
    expect SimVfs.open_ref_has_id([{id: 1, size: 2}], 1) to be yes
    expect SimVfs.open_ref_has_id([{id: 1, size: 2}], 2) to be no
    expect SimVfs.open_ref_has_id([{id: 1, size: 2}], nothing) to be no
    expect SimVfs.open_ref_has_id([{id: 1, size: 2}], "1") to be no
    expect SimVfs.open_ref_has_id([nothing], 1) to be no
    expect SimVfs.open_ref_has_id([7], 1) to be no
    expect SimVfs.open_ref_has_id([{}], 1) to be no
    expect SimVfs.open_ref_has_id([{id: 1}], 1) to be no
    expect SimVfs.open_ref_has_id([{id: "1", size: 2}], 1) to be no
    expect SimVfs.open_ref_has_id([{id: 1, size: -1}], 1) to be no
    expect SimVfs.open_ref_has_id([{id: 1, size: 2}, nothing], 1) to be no
    expect SimVfs.open_ref_has_id_size(nothing, 1, 2) to be no
    expect SimVfs.open_ref_has_id_size(7, 1, 2) to be no
    expect SimVfs.open_ref_has_id_size([{id: 1, size: 2}], 1, 2) to be yes
    expect SimVfs.open_ref_has_id_size([{id: 1, size: 2}], 1, 3) to be no
    expect SimVfs.open_ref_has_id_size([{id: 1, size: 2}], nothing, 2) to be no
    expect SimVfs.open_ref_has_id_size([{id: 1, size: 2}], 1, nothing) to be no
    expect SimVfs.open_ref_has_id_size([{id: 1, size: 2}, 7], 1, 2) to be no
    expect SimVfs.open_ref_has_id_size([{id: 1, size: "2"}], 1, 2) to be no
end

test "tmpfs-vfs: filesystem id construction and duplicate graph ids fail closed"
    import SimVfs
    expect SimVfs.new_fs_with_id(nothing, 1) is nothing to be yes
    expect SimVfs.new_fs_with_id(7, 1) is nothing to be yes
    expect SimVfs.new_fs_with_id("tmpfs", nothing) is nothing to be yes
    expect SimVfs.new_fs_with_id("tmpfs", 0) is nothing to be yes
    expect SimVfs.new_fs_with_id("tmpfs", -1) is nothing to be yes
    expect SimVfs.new_fs_with_id("tmpfs", 1.5) is nothing to be yes
    expect SimVfs.new_fs_with_id("tmpfs", "1") is nothing to be yes
    expect SimVfs.new_fs_with_id("tmpfs", 9007199254740992) is nothing to be yes
    set made to SimVfs.new_fs_with_id("tmpfs", 123)
    expect made is nothing to be no
    expect made.fs_id to be 123
    set child to SimVfs.tmpfs_new()
    set child to SimVfs.fs_write_file(child, "/f.txt", "x", 420).fs
    set child to SimVfs.fs_open(child, "/f.txt", 2).fs
    set alias_root to SimVfs.tmpfs_new()
    set alias_root.fs_id to child.fs_id
    set alias_root.mounts to [{path: "/mnt/x", fs: child}]
    expect length(alias_root.fds.slots) to be 16
    set collected to SimVfs.vfs_collect_open_fs_ids(alias_root)
    expect collected.ok to be no
    expect length(collected.ids) to be 0
    expect SimVfs.vfs_fd_references_fs_id(alias_root, child.fs_id) to be yes
end

test "tmpfs-vfs: fd_table path validation matches the canonical VFS validator"
    import SimVfs
    import SimFdTable
    set unicode_seg to ""
    set i to 0
    while i < 25
        set unicode_seg to unicode_seg + "é"
        set i to i + 1
    end
    set unicode_fits to ""
    set i to 0
    while i < 5
        set unicode_fits to unicode_fits + "/" + unicode_seg
        set i to i + 1
    end
    set boundary_max to unicode_fits + "a"
    set seg63 to "/" + "a"
    set i to 0
    while i < 62
        set seg63 to seg63 + "a"
        set i to i + 1
    end
    set seg64 to seg63 + "a"
    set deep32 to ""
    set i to 0
    while i < 32
        set deep32 to deep32 + "/d"
        set i to i + 1
    end
    set deep33 to deep32 + "/d"
    set cases to [
        "/",
        "/a/b",
        "/héllo",
        bytes_text([47, 101, 204, 129]),
        bytes_text([47, 97, 204, 128, 98]),
        bytes_text([47, 97, 205, 143, 98]),
        bytes_text([47, 97, 239, 184, 128, 98]),
        bytes_text([47, 97, 240, 159, 191, 190, 98]),
        unicode_fits,
        boundary_max,
        unicode_fits + "é",
        seg63,
        seg64,
        deep32,
        deep33,
        "/a/../b",
        "/a//b",
        "/a/",
        "relative"
    ]
    set i to 0
    while i < length(cases)
        set p to cases[i]
        set vfs_ok to no
        if SimVfs.normalize_path(p) is p then
            set vfs_ok to yes
        end
        set t to SimFdTable.table_new(2)
        set opened to SimFdTable.table_open(t, p, 0)
        if vfs_ok is yes then
            expect SimFdTable.path_valid(p) to be yes
            expect opened.ok to be yes
        else
            expect SimFdTable.path_valid(p) to be no
            expect opened.ok to be no
        end
        set i to i + 1
    end
    expect SimFdTable.path_valid(bytes_text([47, 101, 204, 129])) to be no
    expect SimFdTable.path_valid(boundary_max) to be no
    expect SimFdTable.path_valid(unicode_fits) to be yes
end

test "tmpfs-vfs: direct fd read and write entry points validate bounds before early returns"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abcd", 420).fs
    set inode to SimVfs.fs_lookup(fs, "/a.txt").inode
    set bad_offsets to [-1, 1.5, nothing, 9007199254740992, 1073741825]
    set i to 0
    while i < length(bad_offsets)
        set off to bad_offsets[i]
        set zero_wr to SimVfs.fd_write_inode(fs, inode, 1, off, "", "/a.txt", no, yes, 0)
        expect zero_wr.ok to be no
        expect zero_wr.reason to be "bad_offset"
        set append_wr to SimVfs.fd_write_inode(fs, inode, 3, off, "", "/a.txt", no, yes, 0)
        expect append_wr.ok to be no
        expect append_wr.reason to be "bad_offset"
        set data_wr to SimVfs.fd_write_inode(fs, inode, 1, off, "x", "/a.txt", no, yes, 0)
        expect data_wr.ok to be no
        expect data_wr.reason to be "bad_offset"
        set i to i + 1
    end
    set zero_ok to SimVfs.fd_write_inode(fs, inode, 1, 0, "", "/a.txt", no, yes, 0)
    expect zero_ok.ok to be yes
    expect zero_ok.written to be 0
    expect zero_ok.size to be 0
    set bad_lengths to [-1, 1.5, nothing, 9007199254740992, 1073741825]
    set i to 0
    while i < length(bad_lengths)
        set rd_bad to SimVfs.fd_read_inode(inode, 0, 0, bad_lengths[i], 0)
        expect rd_bad.ok to be no
        expect rd_bad.reason to be "bad_length"
        set i to i + 1
    end
    set rd_zero to SimVfs.fd_read_inode(inode, 0, 0, 0, 0)
    expect rd_zero.ok to be yes
    expect rd_zero.data to be ""
    expect rd_zero.take to be 0
    set rd_ok to SimVfs.fd_read_inode(inode, 0, 1, 2, 0)
    expect rd_ok.ok to be yes
    expect rd_ok.data to be "bc"
    expect SimVfs.fd_entry_make(-1, "/x", 0, 0, nothing, 1, "", no, "/x") is nothing to be yes
    expect SimVfs.fd_entry_make(0, "relative", 0, 0, nothing, 1, "", no, "relative") is nothing to be yes
    expect SimVfs.fd_entry_make(0, "/x", 99, 0, nothing, 1, "", no, "/x") is nothing to be yes
    expect SimVfs.fd_entry_make(0, "/x", 0, -1, nothing, 1, "", no, "/x") is nothing to be yes
    expect SimVfs.fd_table_clone({limit: 2, slots: [nothing], open_count: 0}) is nothing to be yes
    expect SimVfs.fd_update_entry(fs.fds, -1, nothing) is nothing to be yes
    expect SimVfs.fd_update_inode_group(fs.fds, 0, 0, inode) is nothing to be yes
end

test "tmpfs-vfs: external_refs lists are count-bounded before cloning or iteration"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(64, 16)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set op to SimVfs.fs_open(fs, "/a.txt", 2)
    set fs to op.fs
    set fs to SimVfs.fs_unlink(fs, "/a.txt").fs
    expect SimVfs.fs_valid(fs) to be yes
    expect length(fs.external_refs) to be 1
    set ref to fs.external_refs[0]
    set over_count to []
    set i to 0
    while i < 17
        set over_count to push(over_count, ref)
        set i to i + 1
    end
    set bad_count to SimVfs.fs_echo(fs)
    set bad_count.external_refs to over_count
    expect SimVfs.fs_valid(bad_count) to be no
    expect SimVfs.fs_clone(bad_count) is nothing to be yes
    expect SimVfs.fs_echo(bad_count).kind to be "invalid"
    set bigfs to SimVfs.tmpfs_new_with(64, 1024)
    set bigfs to SimVfs.fs_write_file(bigfs, "/b.txt", "abc", 420).fs
    set bigop to SimVfs.fs_open(bigfs, "/b.txt", 2)
    set bigfs to bigop.fs
    set bigfs to SimVfs.fs_unlink(bigfs, "/b.txt").fs
    expect SimVfs.fs_valid(bigfs) to be yes
    set bigref to bigfs.external_refs[0]
    set huge_refs to []
    set i to 0
    while i < 1025
        set huge_refs to push(huge_refs, bigref)
        set i to i + 1
    end
    set bad_huge to SimVfs.fs_echo(bigfs)
    set bad_huge.external_refs to huge_refs
    expect SimVfs.fs_valid(bad_huge) to be no
    expect SimVfs.fs_clone(bad_huge) is nothing to be yes
    expect SimVfs.fs_echo(bad_huge).kind to be "invalid"
end

test "tmpfs-vfs: blocks_read_bytes enforces extent bounds against inode size"
    import SimVfs
    set inode to {id: 1, kind: "file", name: "f", mode: 420, size: 3, data: "", blocks: [{start: 0, data: "abc"}], children: [], target: "", dev_expose: no, owner_id: 0}
    set rd to SimVfs.blocks_read_bytes(inode, 0, 3)
    expect length(rd) to be 3
    set short to {id: 1, kind: "file", name: "f", mode: 420, size: 2, data: "", blocks: [{start: 0, data: "abc"}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(short, 0, 2)) to be 0
    set zero_size to {id: 1, kind: "file", name: "f", mode: 420, size: 0, data: "", blocks: [{start: 0, data: "a"}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(zero_size, 0, 1)) to be 0
    set bad_size to {id: 1, kind: "file", name: "f", mode: 420, size: -1, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(bad_size, 0, 1)) to be 0
    set nil_size to {id: 1, kind: "file", name: "f", mode: 420, size: nothing, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(nil_size, 0, 1)) to be 0
    set past_end to {id: 1, kind: "file", name: "f", mode: 420, size: 4, data: "", blocks: [{start: 0, data: "ab"}, {start: 3, data: "de"}], children: [], target: "", dev_expose: no, owner_id: 0}
    expect length(SimVfs.blocks_read_bytes(past_end, 0, 4)) to be 0
end

test "tmpfs-vfs: malformed lookup roots and forged children fail closed"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abc", 420).fs
    set missing_root to fs
    set missing_root.root to nothing
    expect SimVfs.fs_valid(missing_root) to be no
    expect SimVfs.fs_lookup(missing_root, "/").ok to be no
    expect SimVfs.fs_lookup(missing_root, "/").reason to be "bad_fs"
    expect SimVfs.fs_lookup(missing_root, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_open(missing_root, "/a.txt", 0).reason to be "bad_fs"
    expect SimVfs.fs_read_file(missing_root, "/a.txt").reason to be "bad_fs"
    set scalar_root to fs
    set scalar_root.root to "bad"
    expect SimVfs.fs_lookup(scalar_root, "/").reason to be "bad_fs"
    expect SimVfs.fs_lookup_any(SimVfs.fs_mount(SimVfs.vfs_new(), "/mnt/a", fs).fs, "/mnt/a/a.txt").ok to be yes
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.fs_mount(vfs, "/mnt/a", fs).fs
    set bad_mount_fs to vfs
    set mlist to bad_mount_fs.mounts
    set m0 to mlist[0]
    set m0.fs to missing_root
    set mlist to SimVfs.list_set(mlist, 0, m0)
    set bad_mount_fs.mounts to mlist
    expect SimVfs.vfs_lookup(bad_mount_fs, "/mnt/a/a.txt").reason to be "bad_fs"
    set forged to SimVfs.fs_echo(fs)
    set fr to forged.root
    set fk to fr.children
    set fk to SimVfs.list_set(fk, 0, 7)
    set fr.children to fk
    set forged.root to fr
    expect SimVfs.fs_valid(forged) to be no
    expect SimVfs.fs_lookup(forged, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_lookup(forged, "/").reason to be "bad_fs"
    set malformed_child to {id: 2, kind: 7, name: "a.txt", mode: 420, size: 0, data: "", blocks: [], children: "bad", target: "", dev_expose: no, owner_id: 0}
    set forged2 to SimVfs.fs_echo(fs)
    set fr2 to forged2.root
    set fk2 to fr2.children
    set fk2 to SimVfs.list_set(fk2, 0, malformed_child)
    set fr2.children to fk2
    set forged2.root to fr2
    expect SimVfs.fs_valid(forged2) to be no
    expect SimVfs.fs_lookup(forged2, "/a.txt").reason to be "bad_fs"
    expect SimVfs.fs_open(forged2, "/a.txt", 0).reason to be "bad_fs"
end

test "tmpfs-vfs: mounted vfs_list fails closed on corrupt sibling chains"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.tmpfs_mount_with(vfs, "/mnt/a", 64, 16).fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/a.txt", "a").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/mnt/a/b.txt", "b").fs
    set good to SimVfs.vfs_list(vfs, "/mnt/a")
    expect good.ok to be yes
    expect length(good.entries) to be 2
    set lk to SimVfs.resolve_mount(vfs, "/mnt/a")
    set mfs to lk.fs
    set mroot to mfs.root
    set kids to mroot.children
    set k0 to kids[0]
    set k1 to kids[1]
    set k1copy to SimVfs.inode_clone(k1)
    set k1copy.name to k0.name
    set badkids to SimVfs.list_set(kids, 1, k1copy)
    set mroot.children to badkids
    set mfs.root to mroot
    set mounts to vfs.mounts
    set m0 to mounts[0]
    set m0.fs to mfs
    set mounts to SimVfs.list_set(mounts, 0, m0)
    set badvfs to vfs
    set badvfs.mounts to mounts
    expect SimVfs.fs_valid(mfs) to be no
    set dup_list to SimVfs.vfs_list(badvfs, "/mnt/a")
    expect dup_list.ok to be no
    expect dup_list.reason to be "bad_fs"
    expect length(dup_list.entries) to be 0
    set mroot2 to mfs.root
    set kids2 to mroot2.children
    set badkids2 to SimVfs.list_set(kids2, 1, "forged")
    set mroot2.children to badkids2
    set mfs2 to SimVfs.fs_echo(mfs)
    set mfs2.root to mroot2
    set m0.fs to mfs2
    set mounts to SimVfs.list_set(mounts, 0, m0)
    set badvfs2 to vfs
    set badvfs2.mounts to mounts
    expect SimVfs.fs_valid(mfs2) to be no
    set forged_list to SimVfs.vfs_list(badvfs2, "/mnt/a")
    expect forged_list.ok to be no
    expect forged_list.reason to be "bad_fs"
    expect length(forged_list.entries) to be 0
    set missing_root to SimVfs.fs_echo(mfs)
    set missing_root.root to nothing
    set m0.fs to missing_root
    set mounts to SimVfs.list_set(mounts, 0, m0)
    set badvfs3 to vfs
    set badvfs3.mounts to mounts
    set missing_list to SimVfs.vfs_list(badvfs3, "/mnt/a")
    expect missing_list.ok to be no
    expect missing_list.reason to be "bad_fs"
    expect length(missing_list.entries) to be 0
    expect SimVfs.vfs_list(vfs, "/mnt/a/a.txt").reason to be "not_dir"
    expect length(SimVfs.vfs_list(vfs, "/mnt/a/a.txt").entries) to be 0
end

test "tmpfs-vfs: ownerless inodes and non-default callers fail closed"
    import SimVfs
    set fs to SimVfs.tmpfs_new()
    set fs to SimVfs.fs_write_file(fs, "/secret.txt", "secret", 384).fs
    expect SimVfs.fs_read_file(fs, "/secret.txt").data to be "secret"
    set switched to SimVfs.fs_set_caller(fs, 42)
    expect switched.ok to be yes
    expect switched.fs.caller_id to be 42
    expect SimVfs.fs_read_file(switched.fs, "/secret.txt").reason to be "not_readable"
    expect SimVfs.fs_open(switched.fs, "/secret.txt", 0).reason to be "not_readable"
    expect SimVfs.fs_chown(switched.fs, "/secret.txt", 42).reason to be "not_owner"
    set chowned to SimVfs.fs_chown(fs, "/secret.txt", 42)
    expect chowned.ok to be yes
    expect SimVfs.fs_read_file(chowned.fs, "/secret.txt").reason to be "not_readable"
    set owner42 to SimVfs.fs_set_caller(chowned.fs, 42)
    expect SimVfs.fs_read_file(owner42.fs, "/secret.txt").data to be "secret"
    set callerless to SimVfs.fs_echo(fs)
    set callerless.caller_id to nothing
    expect SimVfs.fs_valid(callerless) to be no
    expect SimVfs.fs_lookup(callerless, "/secret.txt").reason to be "bad_fs"
    set ownerless to {id: 2, kind: "file", name: "secret.txt", mode: 384, size: 6, data: "", blocks: [{start: 0, data: "secret"}], children: [], target: "", dev_expose: no}
    expect SimVfs.inode_clone(ownerless) is nothing to be yes
    set ownerless_fs to SimVfs.fs_echo(fs)
    set oroot to ownerless_fs.root
    set okids to oroot.children
    set okids to SimVfs.list_set(okids, 0, ownerless)
    set oroot.children to okids
    set ownerless_fs.root to oroot
    expect SimVfs.fs_valid(ownerless_fs) to be no
    expect SimVfs.fs_lookup(ownerless_fs, "/secret.txt").reason to be "bad_fs"
    expect SimVfs.fs_read_file(ownerless_fs, "/secret.txt").reason to be "bad_fs"
    set nil_owner_fs to SimVfs.fs_echo(fs)
    set nr to nil_owner_fs.root
    set nk to nr.children
    set nf to nk[0]
    set nf.owner_id to nothing
    set nk to SimVfs.list_set(nk, 0, nf)
    set nr.children to nk
    set nil_owner_fs.root to nr
    expect SimVfs.fs_valid(nil_owner_fs) to be no
    expect SimVfs.fs_lookup(nil_owner_fs, "/secret.txt").reason to be "bad_fs"
end

test "tmpfs-vfs: non-root fs_set_inode enforces quota accounting and open descriptor invariants"
    import SimVfs
    set fs to SimVfs.tmpfs_new_with(8, 8)
    set fs to SimVfs.fs_write_file(fs, "/a.txt", "abcd", 420).fs
    expect SimVfs.fs_valid(fs) to be yes
    expect fs.bytes_used to be 4
    set lk to SimVfs.fs_lookup(fs, "/a.txt")
    expect lk.ok to be yes
    set bigger to SimVfs.inode_clone(lk.inode)
    set bigger.size to 12
    set bigger.blocks to [{start: 0, data: "0123456789ab"}]
    set qres to SimVfs.fs_set_inode(fs, "/a.txt", bigger)
    expect qres.ok to be no
    expect qres.reason to be "no_space"
    expect qres.fs.bytes_used to be 4
    expect qres.fs.bytes_peak to be 4
    expect SimVfs.fs_read_file(qres.fs, "/a.txt").data to be "abcd"
    set fits to SimVfs.inode_clone(lk.inode)
    set fits.size to 6
    set fits.blocks to [{start: 0, data: "abcdef"}]
    set fres to SimVfs.fs_set_inode(fs, "/a.txt", fits)
    expect fres.ok to be yes
    expect SimVfs.fs_valid(fres.fs) to be yes
    expect fres.fs.bytes_used to be 6
    expect fres.fs.bytes_peak to be 6
    expect SimVfs.fs_read_file(fres.fs, "/a.txt").data to be "abcdef"
    set op to SimVfs.fs_open(fres.fs, "/a.txt", 2)
    expect op.ok to be yes
    set ofs to op.fs
    set changed to SimVfs.inode_clone(SimVfs.fs_lookup(ofs, "/a.txt").inode)
    set changed.size to 2
    set changed.blocks to [{start: 0, data: "xy"}]
    set fdres to SimVfs.fs_set_inode(ofs, "/a.txt", changed)
    expect fdres.ok to be no
    expect fdres.reason to be "bad_fs"
    expect SimVfs.fs_valid(fdres.fs) to be yes
    expect SimVfs.fs_read_file(fdres.fs, "/a.txt").data to be "abcdef"
end

test "tmpfs-vfs: lookup fast path does not rescan large extent payloads"
    import SimVfs
    set chunk to "a"
    set ci to 0
    while ci < 21
        set chunk to chunk + chunk
        set ci to ci + 1
    end
    set two_mib to 2097152
    set fs to SimVfs.tmpfs_new_with(1073741824, 16)
    set root to fs.root
    set big to {id: 2, kind: "file", name: "big.bin", mode: 420, size: two_mib, data: "", blocks: [{start: 0, data: chunk, len: two_mib}], children: [], target: "", dev_expose: no, owner_id: 0}
    set small to {id: 3, kind: "file", name: "small.txt", mode: 420, size: 2, data: "", blocks: [{start: 0, data: "ok", len: 2}], children: [], target: "", dev_expose: no, owner_id: 0}
    set root.children to [big, small]
    set fs.root to root
    set fs.next_inode to 4
    set fs.inodes_used to 3
    set fs.bytes_used to two_mib + 2
    set fs.bytes_peak to two_mib + 2
    set i to 0
    while i < 64
        set lk to SimVfs.fs_lookup(fs, "/small.txt")
        expect lk.ok to be yes
        expect lk.inode.size to be 2
        expect lk.inode.blocks[0].data to be "ok"
        set i to i + 1
    end
end

test "tmpfs-vfs: filesystem id generation uses full safe range and collision rejection"
    import SimVfs
    set saw_high to no
    set ids to []
    set i to 0
    set limit48 to 281474976710656
    while i < 64
        set fs to SimVfs.tmpfs_new()
        expect SimVfs.fs_valid(fs) to be yes
        expect fs.fs_id >= 1 to be yes
        expect fs.fs_id <= 9007199254740991 to be yes
        if fs.fs_id > limit48 then
            set saw_high to yes
        end
        set ids to push(ids, fs.fs_id)
        set i to i + 1
    end
    expect saw_high to be yes
    set sorted to sort(ids)
    set i to 1
    while i < length(sorted)
        expect sorted[i] is not sorted[i - 1] to be yes
        set i to i + 1
    end
    expect SimVfs.new_fs_with_id("tmpfs", 0) is nothing to be yes
    expect SimVfs.new_fs_with_id("tmpfs", 9007199254740992) is nothing to be yes
    expect SimVfs.new_fs_with_id("tmpfs", 1) is nothing to be no
end
