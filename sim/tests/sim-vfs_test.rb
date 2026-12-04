test "vfs: path canonicalization normalizes dots and slashes"
    import SimVfs
    expect SimVfs.normalize_path("/") to be "/"
    expect SimVfs.normalize_path("") to be "/"
    expect SimVfs.normalize_path("foo") to be "/foo"
    expect SimVfs.normalize_path("/foo/bar") to be "/foo/bar"
    expect SimVfs.normalize_path("/foo//bar///baz") to be "/foo/bar/baz"
    expect SimVfs.normalize_path("/foo/./bar") to be "/foo/bar"
    expect SimVfs.normalize_path("/foo/bar/../baz") to be "/foo/baz"
    expect SimVfs.normalize_path("/foo/bar/../../baz") to be "/baz"
    expect SimVfs.normalize_path("/../a") to be "/a"
    expect SimVfs.normalize_path("/a/b/c/../../..") to be "/"
    expect SimVfs.path_parent("/a/b/c") to be "/a/b"
    expect SimVfs.path_parent("/a") to be "/"
    expect SimVfs.path_parent("/") to be "/"
    expect SimVfs.path_basename("/a/b/c.txt") to be "c.txt"
    expect SimVfs.path_basename("/") to be "/"
    expect SimVfs.path_join("/a/b", "c") to be "/a/b/c"
    expect SimVfs.path_join("/", "dev") to be "/dev"
end

test "vfs: ramfs mkdir write read and list"
    import SimVfs
    set fs to SimVfs.ramfs_new()
    set mk to SimVfs.fs_mkdir(fs, "/etc")
    expect mk.ok to be yes
    set fs to mk.fs
    set wr to SimVfs.fs_write_file(fs, "/etc/hello.txt", "hello", 420)
    expect wr.ok to be yes
    set fs to wr.fs
    set rd to SimVfs.fs_read_file(fs, "/etc/hello.txt")
    expect rd.ok to be yes
    expect rd.data to be "hello"
    set ls to SimVfs.fs_list(fs, "/etc")
    expect ls.ok to be yes
    expect ls.entries[0] to be "hello.txt"
    set bad to SimVfs.fs_read_file(fs, "/etc/missing.txt")
    expect bad.ok to be no
    expect bad.reason to be "not_found"
    set dup to SimVfs.fs_mkdir(fs, "/etc")
    expect dup.ok to be no
    expect dup.reason to be "exists"
end

test "vfs: mkdir_p creates nested paths and rejects file collisions"
    import SimVfs
    set fs to SimVfs.ramfs_new()
    set mk to SimVfs.fs_mkdir_p(fs, "/a/b/c")
    expect mk.ok to be yes
    set fs to mk.fs
    set wr to SimVfs.fs_write_file(fs, "/a/b/c/file.txt", "data", 420)
    expect wr.ok to be yes
    set fs to wr.fs
    set rd to SimVfs.fs_read_file(fs, "/a/b/c/file.txt")
    expect rd.ok to be yes
    expect rd.data to be "data"
    set clash to SimVfs.fs_mkdir_p(fs, "/a/b/c/file.txt")
    expect clash.ok to be no
    expect clash.reason to be "not_dir"
end

test "vfs: unlink removes files and enforces non-empty dir rules"
    import SimVfs
    set fs to SimVfs.ramfs_new()
    set fs to SimVfs.fs_mkdir_p(fs, "/tmp").fs
    set fs to SimVfs.fs_write_file(fs, "/tmp/a.txt", "A", 420).fs
    set rm to SimVfs.fs_unlink(fs, "/tmp/a.txt")
    expect rm.ok to be yes
    set fs to rm.fs
    set miss to SimVfs.fs_read_file(fs, "/tmp/a.txt")
    expect miss.ok to be no
    set fs to SimVfs.fs_write_file(fs, "/tmp/b.txt", "B", 420).fs
    set rmdir_bad to SimVfs.fs_unlink(fs, "/tmp")
    expect rmdir_bad.ok to be no
    expect rmdir_bad.reason to be "not_empty"
end

test "vfs: fd table allocates enforces bounds and closes"
    import SimVfs
    expect O_READ to be 0
    set t to SimVfs.new_fd_table(3)
    set a to SimVfs.fd_alloc(t, "/a", 0)
    expect a.ok to be yes
    expect a.fd to be 0
    set t to a.table
    set b to SimVfs.fd_alloc(t, "/b", 0)
    expect b.ok to be yes
    expect b.fd to be 1
    set t to b.table
    set c to SimVfs.fd_alloc(t, "/c", 0)
    expect c.ok to be yes
    expect c.fd to be 2
    set t to c.table
    set full to SimVfs.fd_alloc(t, "/d", 0)
    expect full.ok to be no
    expect full.reason to be "fd_exhausted"
    set bad_get to SimVfs.fd_get(t, 5)
    expect bad_get.ok to be no
    expect bad_get.reason to be "bad_fd"
    set neg to SimVfs.fd_get(t, -1)
    expect neg.ok to be no
    expect neg.reason to be "bad_fd"
    set closed to SimVfs.fd_close(t, 1)
    expect closed.ok to be yes
    set t to closed.table
    set again to SimVfs.fd_close(t, 1)
    expect again.ok to be no
    expect again.reason to be "bad_fd"
    set reused to SimVfs.fd_alloc(t, "/d", 0)
    expect reused.ok to be yes
    expect reused.fd to be 1
end

test "vfs: open read write close through vfs file descriptors"
    import SimVfs
    expect O_RDWR to be 2
    set vfs to SimVfs.vfs_new()
    set mk to SimVfs.vfs_mkdir_p(vfs, "/home")
    expect mk.ok to be yes
    set vfs to mk.fs
    set wr to SimVfs.vfs_write_file(vfs, "/home/hello.txt", "hello")
    expect wr.ok to be yes
    set vfs to wr.fs
    set op to SimVfs.vfs_open(vfs, "/home/hello.txt", 2)
    expect op.ok to be yes
    set vfs to op.fs
    set rd to SimVfs.vfs_read_fd(vfs, op.fd, 5)
    expect rd.ok to be yes
    expect rd.data to be "hello"
    set vfs to rd.fs
    set rd2 to SimVfs.vfs_read_fd(vfs, op.fd, 5)
    expect rd2.ok to be yes
    expect rd2.data to be ""
    expect rd2.eof to be yes
    set vfs to rd2.fs
    set cl to SimVfs.vfs_close(vfs, op.fd)
    expect cl.ok to be yes
    set vfs to cl.fs
    set bad_read to SimVfs.vfs_read_fd(vfs, op.fd, 1)
    expect bad_read.ok to be no
    expect bad_read.reason to be "bad_fd"
end

test "vfs: open on missing path fails and bad fd writes fail"
    import SimVfs
    expect O_READ to be 0
    set vfs to SimVfs.vfs_new()
    set miss to SimVfs.vfs_open(vfs, "/nope.txt", 0)
    expect miss.ok to be no
    expect miss.reason to be "not_found"
    set bad to SimVfs.vfs_write_fd(vfs, 99, "x")
    expect bad.ok to be no
    expect bad.reason to be "bad_fd"
end

test "vfs: devfs exposes /dev/uart and /dev/null"
    import SimVfs
    set dev to SimVfs.devfs_new()
    set uart to SimVfs.fs_lookup(dev, "/dev/uart")
    expect uart.ok to be yes
    expect uart.inode.kind to be "dev"
    expect uart.inode.target to be "uart"
    set null_dev to SimVfs.fs_lookup(dev, "/dev/null")
    expect null_dev.ok to be yes
    expect null_dev.inode.kind to be "dev"
    expect null_dev.inode.target to be "null"
    set listing to SimVfs.fs_list(dev, "/dev")
    expect listing.ok to be yes
    expect length(listing.entries) to be 2
end

test "vfs: tarfs reader loads simple tar-like entries"
    import SimVfs
    set blob to "etc/hello.txt:hello\nbin/init:run\n"
    set tfs to SimVfs.tarfs_new(blob)
    set rd1 to SimVfs.fs_read_file(tfs, "/etc/hello.txt")
    expect rd1.ok to be yes
    expect rd1.data to be "hello"
    set rd2 to SimVfs.fs_read_file(tfs, "/bin/init")
    expect rd2.ok to be yes
    expect rd2.data to be "run"
    set ls_etc to SimVfs.fs_list(tfs, "/etc")
    expect ls_etc.ok to be yes
    expect ls_etc.entries[0] to be "hello.txt"
end

test "vfs: mount isolation keeps mounted fs separate and visible at mountpoint"
    import SimVfs
    set root to SimVfs.vfs_new()
    set root to SimVfs.vfs_mkdir_p(root, "/mnt/tar").fs
    set root to SimVfs.vfs_write_file(root, "/local.txt", "root").fs
    set tar to SimVfs.tarfs_new("hello.txt:inside\n")
    set m to SimVfs.vfs_mount(root, "/mnt/tar", tar)
    expect m.ok to be yes
    set root to m.fs
    expect SimVfs.fs_mounted(root, "/mnt/tar/hello.txt") to be yes
    expect SimVfs.fs_mounted(root, "/local.txt") to be no
    set rd_mount to SimVfs.vfs_read_file(root, "/mnt/tar/hello.txt")
    expect rd_mount.ok to be yes
    expect rd_mount.data to be "inside"
    set rd_local to SimVfs.vfs_read_file(root, "/local.txt")
    expect rd_local.ok to be yes
    expect rd_local.data to be "root"
    set miss_local to SimVfs.vfs_read_file(root, "/mnt/tar/local.txt")
    expect miss_local.ok to be no
    set miss_mount to SimVfs.vfs_read_file(root, "/hello.txt")
    expect miss_mount.ok to be no
end

test "vfs: stat reports inode metadata for files and dirs"
    import SimVfs
    set vfs to SimVfs.vfs_new()
    set vfs to SimVfs.vfs_mkdir_p(vfs, "/var/log").fs
    set vfs to SimVfs.vfs_write_file(vfs, "/var/log/boot.log", "ok").fs
    set stf to SimVfs.fs_stat(vfs, "/var/log/boot.log")
    expect stf.ok to be yes
    expect stf.kind to be "file"
    expect stf.size to be 2
    set std to SimVfs.fs_stat(vfs, "/var/log")
    expect std.ok to be yes
    expect std.kind to be "dir"
end
