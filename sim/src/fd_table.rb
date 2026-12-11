module SimFdTable
    constant MAX_FDS to 256
    constant MAX_BYTES to 9007199254740991
    constant FD_NONE to -1
    constant FD_CLOEXEC to 1
    constant F_DUPFD to 0
    constant F_DUPFD_CLOEXEC to 1030

    constant O_RDONLY to 0
    constant O_WRONLY to 1
    constant O_RDWR to 2
    constant O_CREAT to 64
    constant O_EXCL to 128
    constant O_TRUNC to 512
    constant O_APPEND to 1024
    constant O_CLOEXEC to 524288

    constant SEEK_SET to 0
    constant SEEK_CUR to 1
    constant SEEK_END to 2

    constant EBADF to 9
    constant EACCES to 13
    constant EINVAL to 22
    constant EMFILE to 24

    to list_set(f001_items, f001_index, f001_value)
        set f001_out to []
        set f001_i to 0
        for each f001_item in f001_items
            if f001_i is f001_index then
                set f001_out to push(f001_out, f001_value)
            else
                set f001_out to push(f001_out, f001_item)
            end
            set f001_i to f001_i + 1
        end
        give back f001_out
    end

    to list_trim_last(f001b_items)
        set f001b_out to []
        set f001b_i to 0
        set f001b_last to length(f001b_items) - 1
        for each f001b_item in f001b_items
            if f001b_i is not f001b_last then
                set f001b_out to push(f001b_out, f001b_item)
            end
            set f001b_i to f001b_i + 1
        end
        give back f001b_out
    end

    to flag_set(f002_flags, f002_bit)
        if f002_bit <= 0 then
            give back no
        end
        if floor(f002_flags / f002_bit) mod 2 is 1 then
            give back yes
        end
        give back no
    end

    to access_mode(f003_flags)
        give back f003_flags mod 4
    end

    to flags_valid(f004_flags)
        if f004_flags < 0 then
            give back no
        end
        if access_mode(f004_flags) is 3 then
            give back no
        end
        give back yes
    end

    to fd_can_read(f005_flags)
        set f005_mode to access_mode(f005_flags)
        if f005_mode is O_RDONLY then
            give back yes
        end
        if f005_mode is O_RDWR then
            give back yes
        end
        give back no
    end

    to fd_can_write(f006_flags)
        set f006_mode to access_mode(f006_flags)
        if f006_mode is O_WRONLY then
            give back yes
        end
        if f006_mode is O_RDWR then
            give back yes
        end
        give back no
    end

    to open_cloexec(f007_flags)
        give back flag_set(f007_flags, O_CLOEXEC)
    end

    to empty_slots(f008_limit)
        set f008_slots to []
        set f008_i to 0
        while f008_i < f008_limit
            set f008_slots to push(f008_slots, nothing)
            set f008_i to f008_i + 1
        end
        give back f008_slots
    end

    to ofd_new(f009_id, f009_kind, f009_path, f009_flags, f009_size)
        give back {
            id: f009_id,
            kind: f009_kind,
            path: f009_path,
            flags: f009_flags,
            offset: 0,
            size: f009_size,
            refs: 0,
            open: yes,
            readable: fd_can_read(f009_flags),
            writable: fd_can_write(f009_flags),
            append: flag_set(f009_flags, O_APPEND),
            reads: 0,
            writes: 0,
            seeks: 0
        }
    end

    to slot_new(f010_ofd_id, f010_cloexec)
        give back {
            open: yes,
            ofd: f010_ofd_id,
            cloexec: f010_cloexec
        }
    end

    to table_new(f011_limit)
        set f011_limit to f011_limit
        if f011_limit <= 0 then
            set f011_limit to MAX_FDS
        end
        give back {
            kind: "fd_table",
            limit: f011_limit,
            slots: empty_slots(f011_limit),
            ofds: [],
            free_ofd_ids: [],
            open_count: 0,
            dup_count: 0,
            dup2_count: 0,
            dup3_count: 0,
            close_count: 0,
            read_bytes: 0,
            write_bytes: 0
        }
    end

    to table_add_ofd(f012_table, f012_kind, f012_path, f012_flags, f012_size)
        if flags_valid(f012_flags) is no then
            give back {ok: no, table: f012_table, ofd: nothing, ofd_id: -1, reason: "bad_flags", errno: EINVAL}
        end
        if f012_size < 0 then
            give back {ok: no, table: f012_table, ofd: nothing, ofd_id: -1, reason: "bad_size", errno: EINVAL}
        end
        if f012_size > MAX_BYTES then
            give back {ok: no, table: f012_table, ofd: nothing, ofd_id: -1, reason: "bad_size", errno: EINVAL}
        end
        if length(f012_table.free_ofd_ids) is 0 and length(f012_table.ofds) >= f012_table.limit then
            give back {ok: no, table: f012_table, ofd: nothing, ofd_id: -1, reason: "emfile", errno: EMFILE}
        end
        set f012_id to -1
        if length(f012_table.free_ofd_ids) > 0 then
            set f012_id to f012_table.free_ofd_ids[length(f012_table.free_ofd_ids) - 1]
            set f012_table.free_ofd_ids to list_trim_last(f012_table.free_ofd_ids)
        else
            set f012_id to length(f012_table.ofds)
        end
        set f012_ofd to ofd_new(f012_id, f012_kind, f012_path, f012_flags, f012_size)
        if f012_id >= length(f012_table.ofds) then
            set f012_table.ofds to push(f012_table.ofds, f012_ofd)
        else
            set f012_table.ofds to list_set(f012_table.ofds, f012_id, f012_ofd)
        end
        give back {
            ok: yes,
            table: f012_table,
            ofd: f012_ofd,
            ofd_id: f012_id,
            reason: "ok",
            errno: 0
        }
    end

    to table_alloc_slot(f014_table, f014_min_fd)
        set f014_start to f014_min_fd
        if f014_start < 0 then
            set f014_start to 0
        end
        if f014_start >= f014_table.limit then
            give back {ok: no, table: f014_table, fd: -1, reason: "emfile"}
        end
        set f014_i to f014_start
        while f014_i < f014_table.limit
            if f014_table.slots[f014_i] is nothing then
                give back {ok: yes, table: f014_table, fd: f014_i, reason: "ok"}
            end
            set f014_i to f014_i + 1
        end
        give back {ok: no, table: f014_table, fd: -1, reason: "emfile"}
    end

    to ofd_get(f015_table, f015_ofd_id)
        if f015_ofd_id < 0 or f015_ofd_id >= length(f015_table.ofds) then
            give back {ok: no, ofd: nothing, reason: "bad_ofd"}
        end
        set f015_ofd to f015_table.ofds[f015_ofd_id]
        if f015_ofd is nothing then
            give back {ok: no, ofd: nothing, reason: "bad_ofd"}
        end
        if f015_ofd.open is no then
            give back {ok: no, ofd: f015_ofd, reason: "closed"}
        end
        give back {ok: yes, ofd: f015_ofd, reason: "ok"}
    end

    to ofd_ref_inc(f016_table, f016_ofd_id)
        set f016_res to ofd_get(f016_table, f016_ofd_id)
        if f016_res.ok is no then
            give back {ok: no, table: f016_table, ofd: nothing, reason: f016_res.reason}
        end
        set f016_ofd to f016_res.ofd
        set f016_ofd.refs to f016_ofd.refs + 1
        set f016_table.ofds to list_set(f016_table.ofds, f016_ofd_id, f016_ofd)
        give back {ok: yes, table: f016_table, ofd: f016_ofd, reason: "ok"}
    end

    to ofd_ref_dec(f017_table, f017_ofd_id)
        set f017_res to ofd_get(f017_table, f017_ofd_id)
        if f017_res.ok is no then
            give back {ok: no, table: f017_table, ofd: nothing, reason: f017_res.reason}
        end
        set f017_ofd to f017_res.ofd
        set f017_refs to f017_ofd.refs - 1
        if f017_refs <= 0 then
            set f017_ofd.refs to 0
            set f017_ofd.open to no
            if f017_table.free_ofd_ids is not nothing then
                set f017_table.free_ofd_ids to push(f017_table.free_ofd_ids, f017_ofd_id)
            end
        else
            set f017_ofd.refs to f017_refs
        end
        set f017_table.ofds to list_set(f017_table.ofds, f017_ofd_id, f017_ofd)
        give back {ok: yes, table: f017_table, ofd: f017_ofd, reason: "ok"}
    end

    to table_install(f013_table, f013_fd, f013_ofd_id, f013_cloexec)
        if f013_fd < 0 or f013_fd >= f013_table.limit then
            give back {ok: no, table: f013_table, fd: -1, reason: "bad_fd", errno: EBADF}
        end
        if f013_ofd_id < 0 or f013_ofd_id >= length(f013_table.ofds) then
            give back {ok: no, table: f013_table, fd: f013_fd, reason: "bad_ofd", errno: EBADF}
        end
        set f013_valid to f013_table.ofds[f013_ofd_id]
        if f013_valid is nothing then
            give back {ok: no, table: f013_table, fd: f013_fd, reason: "bad_ofd", errno: EBADF}
        end
        if f013_valid.open is no then
            give back {ok: no, table: f013_table, fd: f013_fd, reason: "closed", errno: EBADF}
        end
        set f013_old to f013_table.slots[f013_fd]
        set f013_occupied to f013_old is not nothing
        if f013_occupied is yes then
            if f013_old.ofd is f013_ofd_id then
                if f013_cloexec is yes then
                    set f013_old.cloexec to yes
                else
                    set f013_old.cloexec to no
                end
                set f013_table.slots to list_set(f013_table.slots, f013_fd, f013_old)
                give back {
                    ok: yes,
                    table: f013_table,
                    fd: f013_fd,
                    slot: f013_old,
                    reason: "ok",
                    errno: 0
                }
            end
        end
        set f013_inc to ofd_ref_inc(f013_table, f013_ofd_id)
        if f013_inc.ok is no then
            give back {ok: no, table: f013_inc.table, fd: f013_fd, reason: f013_inc.reason, errno: EBADF}
        end
        set f013_table to f013_inc.table
        if f013_occupied is yes then
            set f013_dec to ofd_ref_dec(f013_table, f013_old.ofd)
            if f013_dec.ok is no then
                set f013_rollback to ofd_ref_dec(f013_dec.table, f013_ofd_id)
                give back {ok: no, table: f013_rollback.table, fd: f013_fd, reason: f013_dec.reason, errno: EBADF}
            end
            set f013_table to f013_dec.table
        end
        set f013_slot to slot_new(f013_ofd_id, f013_cloexec)
        set f013_table.slots to list_set(f013_table.slots, f013_fd, f013_slot)
        if f013_occupied is no then
            set f013_table.open_count to f013_table.open_count + 1
        end
        give back {
            ok: yes,
            table: f013_table,
            fd: f013_fd,
            slot: f013_slot,
            ofd: f013_inc.ofd,
            reason: "ok",
            errno: 0
        }
    end

    to table_get(f018_table, f018_fd)
        if f018_fd < 0 or f018_fd >= f018_table.limit then
            give back {
                ok: no,
                table: f018_table,
                fd: f018_fd,
                slot: nothing,
                ofd: nothing,
                entry: nothing,
                record: nothing,
                reason: "bad_fd"
            }
        end
        set f018_slot to f018_table.slots[f018_fd]
        if f018_slot is nothing then
            give back {
                ok: no,
                table: f018_table,
                fd: f018_fd,
                slot: nothing,
                ofd: nothing,
                entry: nothing,
                record: nothing,
                reason: "bad_fd"
            }
        end
        set f018_ofd_res to ofd_get(f018_table, f018_slot.ofd)
        if f018_ofd_res.ok is no then
            give back {
                ok: no,
                table: f018_table,
                fd: f018_fd,
                slot: f018_slot,
                ofd: nothing,
                entry: nothing,
                record: f018_slot,
                reason: f018_ofd_res.reason
            }
        end
        give back {
            ok: yes,
            table: f018_table,
            fd: f018_fd,
            slot: f018_slot,
            ofd: f018_ofd_res.ofd,
            entry: f018_ofd_res.ofd,
            record: f018_slot,
            reason: "ok"
        }
    end

    to table_open_kind(f019_table, f019_path, f019_flags, f019_kind, f019_size)
        if flags_valid(f019_flags) is no then
            give back {
                ok: no,
                table: f019_table,
                fd: -1,
                ofd: nothing,
                entry: nothing,
                reason: "bad_flags",
                errno: EINVAL
            }
        end
        set f019_alloc to table_alloc_slot(f019_table, 0)
        if f019_alloc.ok is no then
            give back {
                ok: no,
                table: f019_table,
                fd: -1,
                ofd: nothing,
                entry: nothing,
                reason: f019_alloc.reason,
                errno: EMFILE
            }
        end
        set f019_added to table_add_ofd(f019_table, f019_kind, f019_path, f019_flags, f019_size)
        if f019_added.ok is no then
            give back {
                ok: no,
                table: f019_added.table,
                fd: -1,
                ofd: nothing,
                entry: nothing,
                reason: f019_added.reason,
                errno: f019_added.errno
            }
        end
        set f019_installed to table_install(f019_added.table, f019_alloc.fd, f019_added.ofd_id, open_cloexec(f019_flags))
        if f019_installed.ok is no then
            set f019_table to f019_installed.table
            set f019_orphan to f019_table.ofds[f019_added.ofd_id]
            if f019_orphan is not nothing then
                set f019_orphan.refs to 0
                set f019_orphan.open to no
                set f019_table.ofds to list_set(f019_table.ofds, f019_added.ofd_id, f019_orphan)
                if f019_table.free_ofd_ids is not nothing then
                    set f019_table.free_ofd_ids to push(f019_table.free_ofd_ids, f019_added.ofd_id)
                end
            end
            give back {
                ok: no,
                table: f019_table,
                fd: -1,
                ofd: nothing,
                entry: nothing,
                reason: f019_installed.reason,
                errno: f019_installed.errno
            }
        end
        set f019_table to f019_installed.table
        give back {
            ok: yes,
            table: f019_table,
            fd: f019_alloc.fd,
            ofd: f019_installed.ofd,
            entry: f019_installed.ofd,
            ofd_id: f019_added.ofd_id,
            reason: "ok",
            errno: 0
        }
    end

    to table_open(f020_table, f020_path, f020_flags)
        give back table_open_kind(f020_table, f020_path, f020_flags, "file", 0)
    end

    to table_open_sized(f021_table, f021_path, f021_flags, f021_size)
        give back table_open_kind(f021_table, f021_path, f021_flags, "file", f021_size)
    end

    to table_close_internal(f022_table, f022_fd)
        set f022_got to table_get(f022_table, f022_fd)
        if f022_got.ok is no then
            give back {
                ok: no,
                table: f022_table,
                fd: f022_fd,
                ofd_id: -1,
                reason: f022_got.reason,
                errno: EBADF
            }
        end
        set f022_dec to ofd_ref_dec(f022_got.table, f022_got.ofd.id)
        set f022_table to f022_dec.table
        set f022_table.slots to list_set(f022_table.slots, f022_fd, nothing)
        set f022_table.open_count to f022_table.open_count - 1
        give back {
            ok: yes,
            table: f022_table,
            fd: f022_fd,
            ofd_id: f022_got.ofd.id,
            refs: f022_dec.ofd.refs,
            reason: "ok",
            errno: 0
        }
    end

    to table_close(f023_table, f023_fd)
        set f023_res to table_close_internal(f023_table, f023_fd)
        if f023_res.ok is no then
            give back f023_res
        end
        set f023_table to f023_res.table
        set f023_table.close_count to f023_table.close_count + 1
        set f023_res.table to f023_table
        give back f023_res
    end

    to table_dup_min(f024_table, f024_oldfd, f024_min_fd)
        if f024_min_fd < 0 or f024_min_fd >= f024_table.limit then
            give back {
                ok: no,
                table: f024_table,
                fd: -1,
                oldfd: f024_oldfd,
                ofd_id: -1,
                reason: "bad_min_fd",
                errno: EINVAL
            }
        end
        set f024_got to table_get(f024_table, f024_oldfd)
        if f024_got.ok is no then
            give back {
                ok: no,
                table: f024_table,
                fd: -1,
                oldfd: f024_oldfd,
                ofd_id: -1,
                reason: f024_got.reason,
                errno: EBADF
            }
        end
        set f024_alloc to table_alloc_slot(f024_got.table, f024_min_fd)
        if f024_alloc.ok is no then
            give back {
                ok: no,
                table: f024_got.table,
                fd: -1,
                oldfd: f024_oldfd,
                ofd_id: -1,
                reason: f024_alloc.reason,
                errno: EMFILE
            }
        end
        set f024_installed to table_install(f024_got.table, f024_alloc.fd, f024_got.ofd.id, no)
        if f024_installed.ok is no then
            give back {
                ok: no,
                table: f024_installed.table,
                fd: -1,
                oldfd: f024_oldfd,
                ofd_id: -1,
                reason: f024_installed.reason,
                errno: f024_installed.errno
            }
        end
        set f024_table to f024_installed.table
        set f024_table.dup_count to f024_table.dup_count + 1
        give back {
            ok: yes,
            table: f024_table,
            fd: f024_alloc.fd,
            oldfd: f024_oldfd,
            ofd_id: f024_got.ofd.id,
            refs: f024_installed.ofd.refs,
            reason: "ok",
            errno: 0
        }
    end

    to table_dup(f025_table, f025_oldfd)
        give back table_dup_min(f025_table, f025_oldfd, 0)
    end

    to table_dup2(f026_table, f026_oldfd, f026_newfd)
        set f026_got to table_get(f026_table, f026_oldfd)
        if f026_got.ok is no then
            give back {
                ok: no,
                table: f026_table,
                fd: -1,
                oldfd: f026_oldfd,
                newfd: f026_newfd,
                ofd_id: -1,
                reason: f026_got.reason,
                errno: EBADF
            }
        end
        if f026_newfd < 0 or f026_newfd >= f026_table.limit then
            give back {
                ok: no,
                table: f026_table,
                fd: -1,
                oldfd: f026_oldfd,
                newfd: f026_newfd,
                ofd_id: -1,
                reason: "bad_fd",
                errno: EBADF
            }
        end
        if f026_oldfd is f026_newfd then
            give back {
                ok: yes,
                table: f026_table,
                fd: f026_newfd,
                oldfd: f026_oldfd,
                newfd: f026_newfd,
                ofd_id: f026_got.ofd.id,
                refs: f026_got.ofd.refs,
                replaced: no,
                reason: "same_fd",
                errno: 0
            }
        end
        set f026_table to f026_got.table
        set f026_replaced to no
        if f026_table.slots[f026_newfd] is not nothing then
            set f026_closed to table_close_internal(f026_table, f026_newfd)
            if f026_closed.ok is no then
                give back {
                    ok: no,
                    table: f026_closed.table,
                    fd: -1,
                    oldfd: f026_oldfd,
                    newfd: f026_newfd,
                    ofd_id: -1,
                    reason: f026_closed.reason,
                    errno: f026_closed.errno
                }
            end
            set f026_table to f026_closed.table
            set f026_replaced to yes
        end
        set f026_installed to table_install(f026_table, f026_newfd, f026_got.ofd.id, no)
        if f026_installed.ok is no then
            give back {
                ok: no,
                table: f026_installed.table,
                fd: -1,
                oldfd: f026_oldfd,
                newfd: f026_newfd,
                ofd_id: -1,
                reason: f026_installed.reason,
                errno: f026_installed.errno
            }
        end
        set f026_table to f026_installed.table
        set f026_table.dup2_count to f026_table.dup2_count + 1
        give back {
            ok: yes,
            table: f026_table,
            fd: f026_newfd,
            oldfd: f026_oldfd,
            newfd: f026_newfd,
            ofd_id: f026_got.ofd.id,
            refs: f026_installed.ofd.refs,
            replaced: f026_replaced,
            reason: "ok",
            errno: 0
        }
    end

    to table_dup3(f027_table, f027_oldfd, f027_newfd, f027_flags)
        if f027_flags is not 0 and f027_flags is not O_CLOEXEC then
            give back {
                ok: no,
                table: f027_table,
                fd: -1,
                oldfd: f027_oldfd,
                newfd: f027_newfd,
                ofd_id: -1,
                reason: "bad_flags",
                errno: EINVAL
            }
        end
        if f027_oldfd is f027_newfd then
            give back {
                ok: no,
                table: f027_table,
                fd: -1,
                oldfd: f027_oldfd,
                newfd: f027_newfd,
                ofd_id: -1,
                reason: "same_fd",
                errno: EINVAL
            }
        end
        set f027_got to table_get(f027_table, f027_oldfd)
        if f027_got.ok is no then
            give back {
                ok: no,
                table: f027_table,
                fd: -1,
                oldfd: f027_oldfd,
                newfd: f027_newfd,
                ofd_id: -1,
                reason: f027_got.reason,
                errno: EBADF
            }
        end
        if f027_newfd < 0 or f027_newfd >= f027_table.limit then
            give back {
                ok: no,
                table: f027_table,
                fd: -1,
                oldfd: f027_oldfd,
                newfd: f027_newfd,
                ofd_id: -1,
                reason: "bad_fd",
                errno: EBADF
            }
        end
        set f027_table to f027_got.table
        set f027_replaced to no
        if f027_table.slots[f027_newfd] is not nothing then
            set f027_closed to table_close_internal(f027_table, f027_newfd)
            if f027_closed.ok is no then
                give back {
                    ok: no,
                    table: f027_closed.table,
                    fd: -1,
                    oldfd: f027_oldfd,
                    newfd: f027_newfd,
                    ofd_id: -1,
                    reason: f027_closed.reason,
                    errno: f027_closed.errno
                }
            end
            set f027_table to f027_closed.table
            set f027_replaced to yes
        end
        set f027_installed to table_install(f027_table, f027_newfd, f027_got.ofd.id, flag_set(f027_flags, O_CLOEXEC))
        if f027_installed.ok is no then
            give back {
                ok: no,
                table: f027_installed.table,
                fd: -1,
                oldfd: f027_oldfd,
                newfd: f027_newfd,
                ofd_id: -1,
                reason: f027_installed.reason,
                errno: f027_installed.errno
            }
        end
        set f027_table to f027_installed.table
        set f027_table.dup3_count to f027_table.dup3_count + 1
        give back {
            ok: yes,
            table: f027_table,
            fd: f027_newfd,
            oldfd: f027_oldfd,
            newfd: f027_newfd,
            ofd_id: f027_got.ofd.id,
            refs: f027_installed.ofd.refs,
            replaced: f027_replaced,
            reason: "ok",
            errno: 0
        }
    end

    to table_set_cloexec(f028_table, f028_fd, f028_value)
        set f028_got to table_get(f028_table, f028_fd)
        if f028_got.ok is no then
            give back {
                ok: no,
                table: f028_table,
                fd: f028_fd,
                cloexec: no,
                reason: f028_got.reason,
                errno: EBADF
            }
        end
        set f028_slot to f028_got.slot
        if f028_value is yes then
            set f028_slot.cloexec to yes
        else
            set f028_slot.cloexec to no
        end
        set f028_table to f028_got.table
        set f028_table.slots to list_set(f028_table.slots, f028_fd, f028_slot)
        give back {
            ok: yes,
            table: f028_table,
            fd: f028_fd,
            cloexec: f028_slot.cloexec,
            reason: "ok",
            errno: 0
        }
    end

    to table_get_cloexec(f029_table, f029_fd)
        set f029_got to table_get(f029_table, f029_fd)
        if f029_got.ok is no then
            give back {
                ok: no,
                table: f029_table,
                fd: f029_fd,
                cloexec: no,
                reason: f029_got.reason,
                errno: EBADF
            }
        end
        give back {
            ok: yes,
            table: f029_got.table,
            fd: f029_fd,
            cloexec: f029_got.slot.cloexec,
            reason: "ok",
            errno: 0
        }
    end

    to table_lseek(f030_table, f030_fd, f030_delta, f030_whence)
        set f030_got to table_get(f030_table, f030_fd)
        if f030_got.ok is no then
            give back {
                ok: no,
                table: f030_table,
                fd: f030_fd,
                offset: -1,
                reason: f030_got.reason,
                errno: EBADF
            }
        end
        set f030_new to -1
        if f030_whence is SEEK_SET then
            set f030_new to f030_delta
        else if f030_whence is SEEK_CUR then
            set f030_new to f030_got.ofd.offset + f030_delta
        else if f030_whence is SEEK_END then
            set f030_new to f030_got.ofd.size + f030_delta
        else
            give back {
                ok: no,
                table: f030_table,
                fd: f030_fd,
                offset: -1,
                reason: "bad_whence",
                errno: EINVAL
            }
        end
        if f030_new < 0 or f030_new > MAX_BYTES then
            give back {
                ok: no,
                table: f030_table,
                fd: f030_fd,
                offset: -1,
                reason: "bad_offset",
                errno: EINVAL
            }
        end
        set f030_ofd to f030_got.ofd
        set f030_ofd.offset to f030_new
        set f030_ofd.seeks to f030_ofd.seeks + 1
        set f030_table to f030_got.table
        set f030_table.ofds to list_set(f030_table.ofds, f030_ofd.id, f030_ofd)
        give back {
            ok: yes,
            table: f030_table,
            fd: f030_fd,
            offset: f030_new,
            reason: "ok",
            errno: 0
        }
    end

    to table_set_offset(f031_table, f031_fd, f031_offset)
        if f031_offset < 0 or f031_offset > MAX_BYTES then
            give back {
                ok: no,
                table: f031_table,
                fd: f031_fd,
                offset: -1,
                reason: "bad_offset",
                errno: EINVAL
            }
        end
        set f031_got to table_get(f031_table, f031_fd)
        if f031_got.ok is no then
            give back {
                ok: no,
                table: f031_table,
                fd: f031_fd,
                offset: -1,
                reason: f031_got.reason,
                errno: EBADF
            }
        end
        set f031_ofd to f031_got.ofd
        set f031_ofd.offset to f031_offset
        set f031_table to f031_got.table
        set f031_table.ofds to list_set(f031_table.ofds, f031_ofd.id, f031_ofd)
        give back {
            ok: yes,
            table: f031_table,
            fd: f031_fd,
            offset: f031_offset,
            reason: "ok",
            errno: 0
        }
    end

    to table_read(f032_table, f032_fd, f032_count)
        if f032_count < 0 or f032_count > MAX_BYTES then
            give back {
                ok: no,
                table: f032_table,
                fd: f032_fd,
                read: 0,
                offset: -1,
                reason: "bad_length",
                errno: EINVAL
            }
        end
        set f032_got to table_get(f032_table, f032_fd)
        if f032_got.ok is no then
            give back {
                ok: no,
                table: f032_table,
                fd: f032_fd,
                read: 0,
                offset: -1,
                reason: f032_got.reason,
                errno: EBADF
            }
        end
        if f032_got.ofd.readable is no then
            give back {
                ok: no,
                table: f032_got.table,
                fd: f032_fd,
                read: 0,
                offset: f032_got.ofd.offset,
                reason: "not_readable",
                errno: EBADF
            }
        end
        set f032_ofd to f032_got.ofd
        set f032_start to f032_ofd.offset
        if f032_start < 0 then
            set f032_start to 0
        end
        set f032_avail to f032_ofd.size - f032_start
        if f032_avail < 0 then
            set f032_avail to 0
        end
        set f032_take to f032_count
        if f032_take > f032_avail then
            set f032_take to f032_avail
        end
        set f032_ofd.offset to f032_start + f032_take
        set f032_ofd.reads to f032_ofd.reads + 1
        set f032_table to f032_got.table
        set f032_table.ofds to list_set(f032_table.ofds, f032_ofd.id, f032_ofd)
        set f032_table.read_bytes to f032_table.read_bytes + f032_take
        give back {
            ok: yes,
            table: f032_table,
            fd: f032_fd,
            read: f032_take,
            offset: f032_ofd.offset,
            reason: "ok",
            errno: 0
        }
    end

    to table_write(f033_table, f033_fd, f033_count)
        if f033_count < 0 or f033_count > MAX_BYTES then
            give back {
                ok: no,
                table: f033_table,
                fd: f033_fd,
                written: 0,
                offset: -1,
                reason: "bad_length",
                errno: EINVAL
            }
        end
        set f033_got to table_get(f033_table, f033_fd)
        if f033_got.ok is no then
            give back {
                ok: no,
                table: f033_table,
                fd: f033_fd,
                written: 0,
                offset: -1,
                reason: f033_got.reason,
                errno: EBADF
            }
        end
        if f033_got.ofd.writable is no then
            give back {
                ok: no,
                table: f033_got.table,
                fd: f033_fd,
                written: 0,
                offset: f033_got.ofd.offset,
                reason: "not_writable",
                errno: EBADF
            }
        end
        set f033_ofd to f033_got.ofd
        set f033_start to f033_ofd.offset
        if f033_ofd.append is yes then
            set f033_start to f033_ofd.size
        end
        if f033_start < 0 then
            set f033_start to 0
        end
        set f033_end to f033_start + f033_count
        if f033_end < f033_start or f033_end > MAX_BYTES then
            give back {
                ok: no,
                table: f033_got.table,
                fd: f033_fd,
                written: 0,
                offset: f033_got.ofd.offset,
                reason: "bad_length",
                errno: EINVAL
            }
        end
        set f033_size to f033_ofd.size
        if f033_end > f033_size then
            set f033_size to f033_end
        end
        set f033_ofd.offset to f033_end
        set f033_ofd.size to f033_size
        set f033_ofd.writes to f033_ofd.writes + 1
        set f033_table to f033_got.table
        set f033_table.ofds to list_set(f033_table.ofds, f033_ofd.id, f033_ofd)
        set f033_table.write_bytes to f033_table.write_bytes + f033_count
        give back {
            ok: yes,
            table: f033_table,
            fd: f033_fd,
            written: f033_count,
            offset: f033_ofd.offset,
            reason: "ok",
            errno: 0
        }
    end

    to table_refs(f034_table, f034_fd)
        set f034_got to table_get(f034_table, f034_fd)
        if f034_got.ok is no then
            give back 0
        end
        give back f034_got.ofd.refs
    end

    to table_offset(f035_table, f035_fd)
        set f035_got to table_get(f035_table, f035_fd)
        if f035_got.ok is no then
            give back -1
        end
        give back f035_got.ofd.offset
    end

    to table_open_count(f036_table)
        give back f036_table.open_count
    end

    to table_ofd_count(f037_table)
        set f037_count to 0
        for each f037_ofd in f037_table.ofds
            if f037_ofd is not nothing then
                if f037_ofd.open is yes then
                    set f037_count to f037_count + 1
                end
            end
        end
        give back f037_count
    end

    to fdtable_new(f038_limit)
        give back table_new(f038_limit)
    end

    to fdt_new(f039_limit)
        give back table_new(f039_limit)
    end

    to new_fd_table(f040_limit)
        give back table_new(f040_limit)
    end

    to fd_alloc(f041_table, f041_path, f041_flags)
        give back table_open(f041_table, f041_path, f041_flags)
    end

    to fd_open(f042_table, f042_path, f042_flags)
        give back table_open(f042_table, f042_path, f042_flags)
    end

    to fd_get(f043_table, f043_fd)
        give back table_get(f043_table, f043_fd)
    end

    to fd_close(f044_table, f044_fd)
        give back table_close(f044_table, f044_fd)
    end

    to fd_dup(f045_table, f045_fd)
        give back table_dup(f045_table, f045_fd)
    end

    to fd_dup_min(f046_table, f046_fd, f046_min_fd)
        give back table_dup_min(f046_table, f046_fd, f046_min_fd)
    end

    to fd_dup2(f047_table, f047_oldfd, f047_newfd)
        give back table_dup2(f047_table, f047_oldfd, f047_newfd)
    end

    to fd_dup3(f048_table, f048_oldfd, f048_newfd, f048_flags)
        give back table_dup3(f048_table, f048_oldfd, f048_newfd, f048_flags)
    end

    to fd_set_cloexec(f049_table, f049_fd, f049_value)
        give back table_set_cloexec(f049_table, f049_fd, f049_value)
    end

    to fd_get_cloexec(f050_table, f050_fd)
        give back table_get_cloexec(f050_table, f050_fd)
    end

    to fd_set_offset(f051_table, f051_fd, f051_offset)
        give back table_set_offset(f051_table, f051_fd, f051_offset)
    end

    to fd_lseek(f052_table, f052_fd, f052_delta, f052_whence)
        give back table_lseek(f052_table, f052_fd, f052_delta, f052_whence)
    end

    to fd_read(f053_table, f053_fd, f053_count)
        give back table_read(f053_table, f053_fd, f053_count)
    end

    to fd_write(f054_table, f054_fd, f054_count)
        give back table_write(f054_table, f054_fd, f054_count)
    end

    export all
end
