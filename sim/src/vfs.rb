module SimVfs
    constant MAX_FDS to 16
    constant FD_NONE to -1
    constant O_READ to 0
    constant O_WRITE to 1
    constant O_RDWR to 2
    constant O_APPEND to 3

    to list_set(v1_items, v1_index, v1_value)
        set v1_out to []
        set v1_i to 0
        for each v1_item in v1_items
            if v1_i is v1_index then
                set v1_out to push(v1_out, v1_value)
            else
                set v1_out to push(v1_out, v1_item)
            end
            set v1_i to v1_i + 1
        end
        give back v1_out
    end

    to clamp_nonneg(v2_n)
        if v2_n < 0 then
            give back 0
        end
        give back v2_n
    end

    to str_len(v3_s)
        give back length(v3_s)
    end

    to str_slice(v4_s, v4_start, v4_count)
        set v4_total to length(v4_s)
        if v4_start < 0 then
            set v4_start to 0
        end
        if v4_start >= v4_total then
            give back ""
        end
        set v4_avail to v4_total - v4_start
        set v4_take to v4_count
        if v4_take < 0 then
            set v4_take to v4_avail
        end
        if v4_take > v4_avail then
            set v4_take to v4_avail
        end
        if v4_take <= 0 then
            give back ""
        end
        give back text.slice(v4_s, v4_start, v4_take)
    end

    to starts_with(v5_s, v5_prefix)
        set v5_slen to str_len(v5_s)
        set v5_plen to str_len(v5_prefix)
        if v5_plen > v5_slen then
            give back no
        end
        if str_slice(v5_s, 0, v5_plen) is v5_prefix then
            give back yes
        end
        give back no
    end

    to path_is_abs(v6_path)
        give back starts_with(v6_path, "/")
    end

    to normalize_path(v7_path)
        set v7_raw to v7_path
        if str_len(v7_raw) is 0 then
            give back "/"
        end
        if path_is_abs(v7_raw) is no then
            set v7_raw to "/" + v7_raw
        end
        set v7_parts to split(v7_raw, "/")
        set v7_stack to []
        for each v7_part in v7_parts
            if v7_part is not "" then
                if v7_part is not "." then
                    if v7_part is ".." then
                        if length(v7_stack) > 0 then
                            set v7_new to []
                            set v7_i to 0
                            set v7_last to length(v7_stack) - 1
                            while v7_i < v7_last
                                set v7_new to push(v7_new, v7_stack[v7_i])
                                set v7_i to v7_i + 1
                            end
                            set v7_stack to v7_new
                        end
                    else
                        set v7_stack to push(v7_stack, v7_part)
                    end
                end
            end
        end
        if length(v7_stack) is 0 then
            give back "/"
        end
        set v7_out to ""
        for each v7_seg in v7_stack
            set v7_out to v7_out + "/" + v7_seg
        end
        give back v7_out
    end

    to path_join(v8_base, v8_name)
        if v8_base is "/" then
            give back normalize_path("/" + v8_name)
        end
        give back normalize_path(v8_base + "/" + v8_name)
    end

    to path_parent(v9_path)
        set v9_norm to normalize_path(v9_path)
        if v9_norm is "/" then
            give back "/"
        end
        set v9_parts to split(v9_norm, "/")
        set v9_stack to []
        for each v9_part in v9_parts
            if v9_part is not "" then
                set v9_stack to push(v9_stack, v9_part)
            end
        end
        if length(v9_stack) <= 1 then
            give back "/"
        end
        set v9_out to ""
        set v9_i to 0
        set v9_last to length(v9_stack) - 1
        while v9_i < v9_last
            set v9_out to v9_out + "/" + v9_stack[v9_i]
            set v9_i to v9_i + 1
        end
        if v9_out is "" then
            give back "/"
        end
        give back v9_out
    end

    to path_basename(v10_path)
        set v10_norm to normalize_path(v10_path)
        if v10_norm is "/" then
            give back "/"
        end
        set v10_parts to split(v10_norm, "/")
        set v10_last to ""
        for each v10_part in v10_parts
            if v10_part is not "" then
                set v10_last to v10_part
            end
        end
        give back v10_last
    end

    to path_parts(v11_path)
        set v11_norm to normalize_path(v11_path)
        set v11_out to []
        set v11_parts to split(v11_norm, "/")
        for each v11_part in v11_parts
            if v11_part is not "" then
                set v11_out to push(v11_out, v11_part)
            end
        end
        give back v11_out
    end

    to new_inode(v12_id, v12_kind, v12_name, v12_mode)
        give back {
            id: v12_id,
            kind: v12_kind,
            name: v12_name,
            mode: v12_mode,
            size: 0,
            data: "",
            children: [],
            target: ""
        }
    end

    to inode_is_dir(v13_inode)
        if v13_inode.kind is "dir" then
            give back yes
        end
        give back no
    end

    to inode_is_file(v14_inode)
        if v14_inode.kind is "file" then
            give back yes
        end
        give back no
    end

    to inode_is_dev(v15_inode)
        if v15_inode.kind is "dev" then
            give back yes
        end
        give back no
    end

    to dir_child_index(v16_inode, v16_name)
        set v16_i to 0
        for each v16_child in v16_inode.children
            if v16_child.name is v16_name then
                give back v16_i
            end
            set v16_i to v16_i + 1
        end
        give back -1
    end

    to dir_has_child(v17_inode, v17_name)
        if dir_child_index(v17_inode, v17_name) >= 0 then
            give back yes
        end
        give back no
    end

    to dir_add_child(v18_inode, v18_child)
        if dir_has_child(v18_inode, v18_child.name) then
            give back {ok: no, inode: v18_inode, reason: "exists"}
        end
        set v18_inode.children to push(v18_inode.children, v18_child)
        give back {ok: yes, inode: v18_inode, reason: "ok"}
    end

    to dir_replace_child(v19_inode, v19_name, v19_child)
        set v19_idx to dir_child_index(v19_inode, v19_name)
        if v19_idx < 0 then
            give back {ok: no, inode: v19_inode, reason: "not_found"}
        end
        set v19_inode.children to list_set(v19_inode.children, v19_idx, v19_child)
        give back {ok: yes, inode: v19_inode, reason: "ok"}
    end

    to dir_remove_child(v20_inode, v20_name)
        set v20_idx to dir_child_index(v20_inode, v20_name)
        if v20_idx < 0 then
            give back {ok: no, inode: v20_inode, reason: "not_found"}
        end
        set v20_out to []
        set v20_i to 0
        for each v20_child in v20_inode.children
            if v20_i is not v20_idx then
                set v20_out to push(v20_out, v20_child)
            end
            set v20_i to v20_i + 1
        end
        set v20_inode.children to v20_out
        give back {ok: yes, inode: v20_inode, reason: "ok"}
    end

    to new_fs(v21_name)
        set v21_root to new_inode(1, "dir", "/", 493)
        give back {
            kind: "vfs",
            name: v21_name,
            next_inode: 2,
            root: v21_root,
            mounts: [],
            fds: [],
            next_fd: 0,
            stat_opens: 0,
            stat_reads: 0,
            stat_writes: 0,
            stat_closes: 0
        }
    end

    to fs_root(v22_fs)
        give back v22_fs.root
    end

    to fs_bump_inode(v23_fs)
        set v23_id to v23_fs.next_inode
        set v23_fs.next_inode to v23_fs.next_inode + 1
        give back {fs: v23_fs, id: v23_id}
    end

    to walk_to(v24_root, v24_path)
        set v24_norm to normalize_path(v24_path)
        if v24_norm is "/" then
            give back {ok: yes, inode: v24_root, parent: nothing, name: "/", reason: "ok"}
        end
        set v24_parts to path_parts(v24_norm)
        set v24_cur to v24_root
        set v24_parent to nothing
        set v24_i to 0
        set v24_last to length(v24_parts) - 1
        while v24_i <= v24_last
            set v24_name to v24_parts[v24_i]
            if v24_cur.kind is not "dir" then
                give back {ok: no, inode: nothing, parent: v24_parent, name: v24_name, reason: "not_dir"}
            end
            set v24_idx to dir_child_index(v24_cur, v24_name)
            if v24_idx < 0 then
                give back {ok: no, inode: nothing, parent: v24_cur, name: v24_name, reason: "not_found", remaining: v24_last - v24_i}
            end
            set v24_parent to v24_cur
            set v24_cur to v24_cur.children[v24_idx]
            set v24_i to v24_i + 1
        end
        give back {ok: yes, inode: v24_cur, parent: v24_parent, name: path_basename(v24_norm), reason: "ok"}
    end

    to fs_lookup(v25_fs, v25_path)
        set v25_res to walk_to(v25_fs.root, v25_path)
        if v25_res.ok is no then
            give back {ok: no, reason: v25_res.reason, path: normalize_path(v25_path)}
        end
        give back {ok: yes, inode: v25_res.inode, path: normalize_path(v25_path), reason: "ok"}
    end

    to replace_node_at(v26_root, v26_parts, v26_depth, v26_new_node)
        if v26_depth >= length(v26_parts) then
            give back {ok: yes, inode: v26_new_node, reason: "ok"}
        end
        set v26_name to v26_parts[v26_depth]
        set v26_idx to dir_child_index(v26_root, v26_name)
        if v26_idx < 0 then
            give back {ok: no, inode: v26_root, reason: "not_found"}
        end
        set v26_child to v26_root.children[v26_idx]
        if v26_depth is (length(v26_parts) - 1) then
            set v26_root.children to list_set(v26_root.children, v26_idx, v26_new_node)
            give back {ok: yes, inode: v26_root, reason: "ok"}
        end
        if v26_child.kind is not "dir" then
            give back {ok: no, inode: v26_root, reason: "not_dir"}
        end
        set v26_res to replace_node_at(v26_child, v26_parts, v26_depth + 1, v26_new_node)
        if v26_res.ok is no then
            give back v26_res
        end
        set v26_root.children to list_set(v26_root.children, v26_idx, v26_res.inode)
        give back {ok: yes, inode: v26_root, reason: "ok"}
    end

    to fs_set_inode(v27_fs, v27_path, v27_inode)
        set v27_norm to normalize_path(v27_path)
        if v27_norm is "/" then
            set v27_fs.root to v27_inode
            give back {ok: yes, fs: v27_fs, reason: "ok"}
        end
        set v27_parts to path_parts(v27_norm)
        set v27_res to replace_node_at(v27_fs.root, v27_parts, 0, v27_inode)
        if v27_res.ok is no then
            give back {ok: no, fs: v27_fs, reason: v27_res.reason}
        end
        set v27_fs.root to v27_res.inode
        give back {ok: yes, fs: v27_fs, reason: "ok"}
    end

    to fs_mkdir_p(v28_fs, v28_path)
        set v28_norm to normalize_path(v28_path)
        if v28_norm is "/" then
            give back {ok: yes, fs: v28_fs, reason: "ok"}
        end
        set v28_parts to path_parts(v28_norm)
        set v28_cur_path to "/"
        set v28_i to 0
        while v28_i < length(v28_parts)
            set v28_name to v28_parts[v28_i]
            set v28_next_path to SimVfs.path_join(v28_cur_path, v28_name)
            set v28_lookup to fs_lookup(v28_fs, v28_next_path)
            if v28_lookup.ok is yes then
                if v28_lookup.inode.kind is not "dir" then
                    give back {ok: no, fs: v28_fs, reason: "not_dir", path: v28_next_path}
                end
            else
                set v28_parent_res to fs_lookup(v28_fs, v28_cur_path)
                if v28_parent_res.ok is no then
                    give back {ok: no, fs: v28_fs, reason: "not_found", path: v28_cur_path}
                end
                set v28_parent to v28_parent_res.inode
                if v28_parent.kind is not "dir" then
                    give back {ok: no, fs: v28_fs, reason: "not_dir", path: v28_cur_path}
                end
                set v28_bumped to fs_bump_inode(v28_fs)
                set v28_fs to v28_bumped.fs
                set v28_new_dir to new_inode(v28_bumped.id, "dir", v28_name, 493)
                set v28_added to dir_add_child(v28_parent, v28_new_dir)
                if v28_added.ok is no then
                    give back {ok: no, fs: v28_fs, reason: v28_added.reason, path: v28_next_path}
                end
                set v28_set to fs_set_inode(v28_fs, v28_cur_path, v28_added.inode)
                if v28_set.ok is no then
                    give back {ok: no, fs: v28_fs, reason: v28_set.reason, path: v28_cur_path}
                end
                set v28_fs to v28_set.fs
            end
            set v28_cur_path to v28_next_path
            set v28_i to v28_i + 1
        end
        give back {ok: yes, fs: v28_fs, path: v28_norm, reason: "ok"}
    end

    to fs_mkdir(v29_fs, v29_path)
        set v29_norm to normalize_path(v29_path)
        if v29_norm is "/" then
            give back {ok: no, fs: v29_fs, reason: "exists", path: v29_norm}
        end
        set v29_parent_path to SimVfs.path_parent(v29_norm)
        set v29_name to path_basename(v29_norm)
        set v29_parent_res to fs_lookup(v29_fs, v29_parent_path)
        if v29_parent_res.ok is no then
            give back {ok: no, fs: v29_fs, reason: "not_found", path: v29_parent_path}
        end
        set v29_parent to v29_parent_res.inode
        if v29_parent.kind is not "dir" then
            give back {ok: no, fs: v29_fs, reason: "not_dir", path: v29_parent_path}
        end
        if dir_has_child(v29_parent, v29_name) then
            give back {ok: no, fs: v29_fs, reason: "exists", path: v29_norm}
        end
        set v29_bumped to fs_bump_inode(v29_fs)
        set v29_fs to v29_bumped.fs
        set v29_dir to new_inode(v29_bumped.id, "dir", v29_name, 493)
        set v29_added to dir_add_child(v29_parent, v29_dir)
        if v29_added.ok is no then
            give back {ok: no, fs: v29_fs, reason: v29_added.reason, path: v29_norm}
        end
        set v29_set to fs_set_inode(v29_fs, v29_parent_path, v29_added.inode)
        if v29_set.ok is no then
            give back {ok: no, fs: v29_fs, reason: v29_set.reason}
        end
        set v29_fs to v29_set.fs
        give back {ok: yes, fs: v29_fs, path: v29_norm, reason: "ok"}
    end

    to fs_write_file(v30_fs, v30_path, v30_data, v30_mode)
        set v30_norm to normalize_path(v30_path)
        if v30_norm is "/" then
            give back {ok: no, fs: v30_fs, reason: "is_dir"}
        end
        set v30_parent_path to SimVfs.path_parent(v30_norm)
        set v30_name to path_basename(v30_norm)
        set v30_parent_res to fs_lookup(v30_fs, v30_parent_path)
        if v30_parent_res.ok is no then
            give back {ok: no, fs: v30_fs, reason: "not_found", path: v30_parent_path}
        end
        set v30_parent to v30_parent_res.inode
        if v30_parent.kind is not "dir" then
            give back {ok: no, fs: v30_fs, reason: "not_dir", path: v30_parent_path}
        end
        set v30_existing_idx to dir_child_index(v30_parent, v30_name)
        if v30_existing_idx >= 0 then
            set v30_existing to v30_parent.children[v30_existing_idx]
            if v30_existing.kind is "dir" then
                give back {ok: no, fs: v30_fs, reason: "is_dir"}
            end
            set v30_existing.data to v30_data
            set v30_existing.size to str_len(v30_data)
            set v30_existing.mode to v30_mode
            set v30_repl to dir_replace_child(v30_parent, v30_name, v30_existing)
            if v30_repl.ok is no then
                give back {ok: no, fs: v30_fs, reason: v30_repl.reason}
            end
            set v30_set to fs_set_inode(v30_fs, v30_parent_path, v30_repl.inode)
            if v30_set.ok is no then
                give back {ok: no, fs: v30_fs, reason: v30_set.reason}
            end
            set v30_fs to v30_set.fs
            give back {ok: yes, fs: v30_fs, path: v30_norm, inode: v30_existing, reason: "ok"}
        end
        set v30_bumped to fs_bump_inode(v30_fs)
        set v30_fs to v30_bumped.fs
        set v30_inode to new_inode(v30_bumped.id, "file", v30_name, v30_mode)
        set v30_inode.data to v30_data
        set v30_inode.size to str_len(v30_data)
        set v30_added to dir_add_child(v30_parent, v30_inode)
        if v30_added.ok is no then
            give back {ok: no, fs: v30_fs, reason: v30_added.reason}
        end
        set v30_set2 to fs_set_inode(v30_fs, v30_parent_path, v30_added.inode)
        if v30_set2.ok is no then
            give back {ok: no, fs: v30_fs, reason: v30_set2.reason}
        end
        set v30_fs to v30_set2.fs
        give back {ok: yes, fs: v30_fs, path: v30_norm, inode: v30_inode, reason: "ok"}
    end

    to fs_mkdev(v31_fs, v31_path, v31_target, v31_mode)
        set v31_norm to normalize_path(v31_path)
        if v31_norm is "/" then
            give back {ok: no, fs: v31_fs, reason: "is_dir"}
        end
        set v31_parent_path to SimVfs.path_parent(v31_norm)
        set v31_name to path_basename(v31_norm)
        set v31_parent_res to fs_lookup(v31_fs, v31_parent_path)
        if v31_parent_res.ok is no then
            give back {ok: no, fs: v31_fs, reason: "not_found", path: v31_parent_path}
        end
        set v31_parent to v31_parent_res.inode
        if v31_parent.kind is not "dir" then
            give back {ok: no, fs: v31_fs, reason: "not_dir"}
        end
        if dir_has_child(v31_parent, v31_name) then
            give back {ok: no, fs: v31_fs, reason: "exists"}
        end
        set v31_bumped to fs_bump_inode(v31_fs)
        set v31_fs to v31_bumped.fs
        set v31_inode to new_inode(v31_bumped.id, "dev", v31_name, v31_mode)
        set v31_inode.target to v31_target
        set v31_added to dir_add_child(v31_parent, v31_inode)
        if v31_added.ok is no then
            give back {ok: no, fs: v31_fs, reason: v31_added.reason}
        end
        set v31_set to fs_set_inode(v31_fs, v31_parent_path, v31_added.inode)
        if v31_set.ok is no then
            give back {ok: no, fs: v31_fs, reason: v31_set.reason}
        end
        set v31_fs to v31_set.fs
        give back {ok: yes, fs: v31_fs, path: v31_norm, inode: v31_inode, reason: "ok"}
    end

    to fs_read_file(v32_fs, v32_path)
        set v32_norm to normalize_path(v32_path)
        set v32_res to fs_lookup(v32_fs, v32_norm)
        if v32_res.ok is no then
            give back {ok: no, reason: v32_res.reason, path: v32_norm}
        end
        set v32_inode to v32_res.inode
        if v32_inode.kind is "dir" then
            give back {ok: no, reason: "is_dir", path: v32_norm}
        end
        if v32_inode.kind is "dev" then
            if v32_inode.target is "null" then
                give back {ok: yes, data: "", inode: v32_inode, path: v32_norm, reason: "ok"}
            end
            give back {ok: yes, data: v32_inode.target, inode: v32_inode, path: v32_norm, reason: "ok"}
        end
        give back {ok: yes, data: v32_inode.data, inode: v32_inode, path: v32_norm, reason: "ok"}
    end

    to fs_unlink(v33_fs, v33_path)
        set v33_norm to normalize_path(v33_path)
        if v33_norm is "/" then
            give back {ok: no, fs: v33_fs, reason: "is_dir"}
        end
        set v33_parent_path to SimVfs.path_parent(v33_norm)
        set v33_name to path_basename(v33_norm)
        set v33_parent_res to fs_lookup(v33_fs, v33_parent_path)
        if v33_parent_res.ok is no then
            give back {ok: no, fs: v33_fs, reason: "not_found"}
        end
        set v33_parent to v33_parent_res.inode
        set v33_idx to dir_child_index(v33_parent, v33_name)
        if v33_idx < 0 then
            give back {ok: no, fs: v33_fs, reason: "not_found"}
        end
        set v33_target to v33_parent.children[v33_idx]
        if v33_target.kind is "dir" then
            if length(v33_target.children) > 0 then
                give back {ok: no, fs: v33_fs, reason: "not_empty"}
            end
        end
        set v33_removed to dir_remove_child(v33_parent, v33_name)
        if v33_removed.ok is no then
            give back {ok: no, fs: v33_fs, reason: v33_removed.reason}
        end
        set v33_set to fs_set_inode(v33_fs, v33_parent_path, v33_removed.inode)
        if v33_set.ok is no then
            give back {ok: no, fs: v33_fs, reason: v33_set.reason}
        end
        set v33_fs to v33_set.fs
        give back {ok: yes, fs: v33_fs, path: v33_norm, reason: "ok"}
    end

    to fs_list(v34_fs, v34_path)
        set v34_norm to normalize_path(v34_path)
        set v34_res to fs_lookup(v34_fs, v34_norm)
        if v34_res.ok is no then
            give back {ok: no, reason: v34_res.reason, entries: []}
        end
        if v34_res.inode.kind is not "dir" then
            give back {ok: no, reason: "not_dir", entries: []}
        end
        set v34_names to []
        for each v34_child in v34_res.inode.children
            set v34_names to push(v34_names, v34_child.name)
        end
        give back {ok: yes, entries: v34_names, reason: "ok"}
    end

    to new_fd_table(v35_limit)
        set v35_n to v35_limit
        if v35_n <= 0 then
            set v35_n to MAX_FDS
        end
        set v35_slots to []
        set v35_i to 0
        while v35_i < v35_n
            set v35_slots to push(v35_slots, nothing)
            set v35_i to v35_i + 1
        end
        give back {limit: v35_n, slots: v35_slots, open_count: 0}
    end

    to flags_valid(v65_flags)
        if v65_flags is O_READ then
            give back yes
        end
        if v65_flags is O_WRITE then
            give back yes
        end
        if v65_flags is O_RDWR then
            give back yes
        end
        if v65_flags is O_APPEND then
            give back yes
        end
        give back no
    end

    to fd_alloc(v36_table, v36_path, v36_flags)
        if flags_valid(v36_flags) is no then
            give back {ok: no, table: v36_table, fd: FD_NONE, reason: "bad_flags"}
        end
        set v36_i to 0
        while v36_i < v36_table.limit
            if v36_table.slots[v36_i] is nothing then
                set v36_entry to {fd: v36_i, path: v36_path, flags: v36_flags, offset: 0, open: yes}
                set v36_table.slots to list_set(v36_table.slots, v36_i, v36_entry)
                set v36_table.open_count to v36_table.open_count + 1
                give back {ok: yes, table: v36_table, fd: v36_i, entry: v36_entry, reason: "ok"}
            end
            set v36_i to v36_i + 1
        end
        give back {ok: no, table: v36_table, fd: FD_NONE, reason: "fd_exhausted"}
    end

    to fd_get(v37_table, v37_fd)
        if v37_fd < 0 or v37_fd >= v37_table.limit then
            give back {ok: no, reason: "bad_fd"}
        end
        set v37_entry to v37_table.slots[v37_fd]
        if v37_entry is nothing then
            give back {ok: no, reason: "bad_fd"}
        end
        if v37_entry.open is no then
            give back {ok: no, reason: "bad_fd"}
        end
        give back {ok: yes, entry: v37_entry, reason: "ok"}
    end

    to fd_close(v38_table, v38_fd)
        if v38_fd < 0 or v38_fd >= v38_table.limit then
            give back {ok: no, table: v38_table, reason: "bad_fd"}
        end
        set v38_entry to v38_table.slots[v38_fd]
        if v38_entry is nothing then
            give back {ok: no, table: v38_table, reason: "bad_fd"}
        end
        if v38_entry.open is no then
            give back {ok: no, table: v38_table, reason: "bad_fd"}
        end
        set v38_table.slots to list_set(v38_table.slots, v38_fd, nothing)
        set v38_table.open_count to v38_table.open_count - 1
        give back {ok: yes, table: v38_table, reason: "ok"}
    end

    to fd_set_offset(v39_table, v39_fd, v39_offset)
        set v39_res to fd_get(v39_table, v39_fd)
        if v39_res.ok is no then
            give back {ok: no, table: v39_table, reason: v39_res.reason}
        end
        set v39_entry to v39_res.entry
        set v39_entry.offset to clamp_nonneg(v39_offset)
        set v39_table.slots to list_set(v39_table.slots, v39_fd, v39_entry)
        give back {ok: yes, table: v39_table, entry: v39_entry, reason: "ok"}
    end

    to fs_open(v40_fs, v40_path, v40_flags)
        set v40_norm to normalize_path(v40_path)
        set v40_lookup to fs_lookup(v40_fs, v40_norm)
        if v40_lookup.ok is no then
            give back {ok: no, fs: v40_fs, reason: v40_lookup.reason, path: v40_norm}
        end
        set v40_alloc to fd_alloc(v40_fs.fds, v40_norm, v40_flags)
        if v40_alloc.ok is no then
            give back {ok: no, fs: v40_fs, reason: v40_alloc.reason}
        end
        set v40_fs.fds to v40_alloc.table
        set v40_fs.stat_opens to v40_fs.stat_opens + 1
        give back {ok: yes, fs: v40_fs, fd: v40_alloc.fd, path: v40_norm, reason: "ok"}
    end

    to fs_close(v41_fs, v41_fd)
        set v41_closed to fd_close(v41_fs.fds, v41_fd)
        if v41_closed.ok is no then
            give back {ok: no, fs: v41_fs, reason: v41_closed.reason}
        end
        set v41_fs.fds to v41_closed.table
        set v41_fs.stat_closes to v41_fs.stat_closes + 1
        give back {ok: yes, fs: v41_fs, reason: "ok"}
    end

    to fs_read_fd(v42_fs, v42_fd, v42_len)
        set v42_got to fd_get(v42_fs.fds, v42_fd)
        if v42_got.ok is no then
            give back {ok: no, fs: v42_fs, reason: v42_got.reason}
        end
        set v42_entry to v42_got.entry
        set v42_read to fs_read_file(v42_fs, v42_entry.path)
        if v42_read.ok is no then
            give back {ok: no, fs: v42_fs, reason: v42_read.reason}
        end
        set v42_data to v42_read.data
        set v42_total to str_len(v42_data)
        set v42_off to v42_entry.offset
        if v42_off >= v42_total then
            give back {ok: yes, fs: v42_fs, data: "", eof: yes, reason: "ok"}
        end
        set v42_take to v42_len
        if v42_take < 0 then
            set v42_take to v42_total - v42_off
        end
        if v42_off + v42_take > v42_total then
            set v42_take to v42_total - v42_off
        end
        set v42_chunk to str_slice(v42_data, v42_off, v42_take)
        set v42_bumped to fd_set_offset(v42_fs.fds, v42_fd, v42_off + v42_take)
        set v42_fs.fds to v42_bumped.table
        set v42_fs.stat_reads to v42_fs.stat_reads + 1
        give back {ok: yes, fs: v42_fs, data: v42_chunk, eof: no, reason: "ok"}
    end

    to fs_write_fd(v43_fs, v43_fd, v43_data)
        set v43_got to fd_get(v43_fs.fds, v43_fd)
        if v43_got.ok is no then
            give back {ok: no, fs: v43_fs, reason: v43_got.reason}
        end
        set v43_entry to v43_got.entry
        if v43_entry.flags is O_READ then
            give back {ok: no, fs: v43_fs, reason: "not_writable"}
        end
        set v43_path to v43_entry.path
        set v43_existing to fs_read_file(v43_fs, v43_path)
        set v43_base to ""
        if v43_existing.ok is yes then
            set v43_base to v43_existing.data
        end
        set v43_new_data to v43_base
        if v43_entry.flags is O_APPEND then
            set v43_new_data to v43_base + v43_data
        else
            if v43_entry.offset is 0 then
                set v43_new_data to v43_data
            else
                set v43_head to str_slice(v43_base, 0, v43_entry.offset)
                set v43_new_data to v43_head + v43_data
            end
        end
        set v43_written to fs_write_file(v43_fs, v43_path, v43_new_data, 420)
        if v43_written.ok is no then
            give back {ok: no, fs: v43_fs, reason: v43_written.reason}
        end
        set v43_fs to v43_written.fs
        set v43_new_off to str_len(v43_new_data)
        set v43_bumped to fd_set_offset(v43_fs.fds, v43_fd, v43_new_off)
        set v43_fs.fds to v43_bumped.table
        set v43_fs.stat_writes to v43_fs.stat_writes + 1
        give back {ok: yes, fs: v43_fs, size: str_len(v43_data), reason: "ok"}
    end

    to new_mount(v44_path, v44_fs)
        give back {path: normalize_path(v44_path), fs: v44_fs}
    end

    to fs_mount(v45_fs, v45_path, v45_mounted_fs)
        set v45_norm to normalize_path(v45_path)
        set v45_mk to fs_mkdir_p(v45_fs, v45_norm)
        if v45_mk.ok is no then
            set v45_existing to fs_lookup(v45_fs, v45_norm)
            if v45_existing.ok is no then
                give back {ok: no, fs: v45_fs, reason: v45_mk.reason}
            end
            if v45_existing.inode.kind is not "dir" then
                give back {ok: no, fs: v45_fs, reason: "not_dir"}
            end
        else
            set v45_fs to v45_mk.fs
        end
        set v45_mounts to []
        set v45_replaced to no
        for each v45_m in v45_fs.mounts
            if v45_m.path is v45_norm then
                set v45_mounts to push(v45_mounts, new_mount(v45_norm, v45_mounted_fs))
                set v45_replaced to yes
            else
                set v45_mounts to push(v45_mounts, v45_m)
            end
        end
        if v45_replaced is no then
            set v45_mounts to push(v45_mounts, new_mount(v45_norm, v45_mounted_fs))
        end
        set v45_fs.mounts to v45_mounts
        give back {ok: yes, fs: v45_fs, path: v45_norm, reason: "ok"}
    end

    to resolve_mount(v46_fs, v46_path)
        set v46_norm to normalize_path(v46_path)
        set v46_best to nothing
        set v46_best_len to -1
        for each v46_m in v46_fs.mounts
            set v46_mp to v46_m.path
            set v46_mplen to str_len(v46_mp)
            set v46_match to no
            if v46_mp is "/" then
                set v46_match to yes
            else
                if v46_norm is v46_mp then
                    set v46_match to yes
                else
                    if starts_with(v46_norm, v46_mp + "/") then
                        set v46_match to yes
                    end
                end
            end
            if v46_match then
                if v46_mplen > v46_best_len then
                    set v46_best to v46_m
                    set v46_best_len to v46_mplen
                end
            end
        end
        if v46_best is nothing then
            give back {mounted: no, fs: v46_fs, rel_path: v46_norm, mount_path: ""}
        end
        set v46_rel to "/"
        if v46_norm is v46_best.path then
            set v46_rel to "/"
        else
            set v46_mp_len to str_len(v46_best.path)
            set v46_rest to str_slice(v46_norm, v46_mp_len, str_len(v46_norm) - v46_mp_len)
            set v46_rel to normalize_path(v46_rest)
        end
        give back {mounted: yes, fs: v46_best.fs, rel_path: v46_rel, mount_path: v46_best.path}
    end

    to fs_lookup_any(v47_fs, v47_path)
        set v47_norm to normalize_path(v47_path)
        set v47_res to resolve_mount(v47_fs, v47_norm)
        if v47_res.mounted then
            set v47_inner to fs_lookup(v47_res.fs, v47_res.rel_path)
            if v47_inner.ok is no then
                give back {ok: no, reason: v47_inner.reason, path: v47_norm}
            end
            give back {ok: yes, inode: v47_inner.inode, path: v47_norm, mounted: yes, mount_path: v47_res.mount_path, reason: "ok"}
        end
        give back fs_lookup(v47_fs, v47_norm)
    end

    to ramfs_new()
        set v70_fs to new_fs("ramfs")
        set v70_fs.fds to new_fd_table(MAX_FDS)
        give back v70_fs
    end

    to devfs_new()
        set v48_fs to new_fs("devfs")
        set v48_fs.fds to new_fd_table(MAX_FDS)
        set v48_mk to fs_mkdir_p(v48_fs, "/dev")
        set v48_fs to v48_mk.fs
        set v48_uart to fs_mkdev(v48_fs, "/dev/uart", "uart", 438)
        if v48_uart.ok then
            set v48_fs to v48_uart.fs
        end
        set v48_null to fs_mkdev(v48_fs, "/dev/null", "null", 438)
        if v48_null.ok then
            set v48_fs to v48_null.fs
        end
        give back v48_fs
    end

    to tar_split_fields(v49_line)
        give back split(v49_line, ":")
    end

    to tarfs_new(v50_blob)
        set v50_fs to new_fs("tarfs")
        set v50_fs.fds to new_fd_table(MAX_FDS)
        set v50_lines to split(v50_blob, "\n")
        for each v50_line in v50_lines
            set v50_len to str_len(v50_line)
            if v50_len > 0 then
                set v50_parts to tar_split_fields(v50_line)
                if length(v50_parts) >= 2 then
                    set v50_name to v50_parts[0]
                    set v50_data to v50_parts[1]
                    if length(v50_parts) > 2 then
                        set v50_i to 2
                        while v50_i < length(v50_parts)
                            set v50_data to v50_data + ":" + v50_parts[v50_i]
                            set v50_i to v50_i + 1
                        end
                    end
                    set v50_path to normalize_path("/" + v50_name)
                    set v50_parent to SimVfs.path_parent(v50_path)
                    set v50_mk to fs_mkdir_p(v50_fs, v50_parent)
                    set v50_fs to v50_mk.fs
                    set v50_wr to fs_write_file(v50_fs, v50_path, v50_data, 292)
                    if v50_wr.ok then
                        set v50_fs to v50_wr.fs
                    end
                end
            end
        end
        give back v50_fs
    end

    to vfs_new()
        set v51_fs to new_fs("vfs")
        set v51_fs.fds to new_fd_table(MAX_FDS)
        set v51_mk_dev to fs_mkdir_p(v51_fs, "/dev")
        set v51_fs to v51_mk_dev.fs
        set v51_mk_mnt to fs_mkdir_p(v51_fs, "/mnt")
        set v51_fs to v51_mk_mnt.fs
        give back v51_fs
    end

    to vfs_mount(v52_vfs, v52_path, v52_fs)
        give back fs_mount(v52_vfs, v52_path, v52_fs)
    end

    to vfs_mkdir(v53_vfs, v53_path)
        set v53_norm to normalize_path(v53_path)
        set v53_res to resolve_mount(v53_vfs, v53_norm)
        if v53_res.mounted then
            set v53_mk to fs_mkdir(v53_res.fs, v53_res.rel_path)
            if v53_mk.ok is no then
                give back {ok: no, fs: v53_vfs, reason: v53_mk.reason, path: v53_norm}
            end
            set v53_mounts to []
            for each v53_m in v53_vfs.mounts
                if v53_m.path is v53_res.mount_path then
                    set v53_mounts to push(v53_mounts, new_mount(v53_m.path, v53_mk.fs))
                else
                    set v53_mounts to push(v53_mounts, v53_m)
                end
            end
            set v53_vfs.mounts to v53_mounts
            give back {ok: yes, fs: v53_vfs, path: v53_norm, reason: "ok"}
        end
        give back fs_mkdir(v53_vfs, v53_norm)
    end

    to vfs_mkdir_p(v54_vfs, v54_path)
        set v54_norm to normalize_path(v54_path)
        set v54_res to resolve_mount(v54_vfs, v54_norm)
        if v54_res.mounted then
            set v54_mk to fs_mkdir_p(v54_res.fs, v54_res.rel_path)
            if v54_mk.ok is no then
                give back {ok: no, fs: v54_vfs, reason: v54_mk.reason, path: v54_norm}
            end
            set v54_mounts to []
            for each v54_m in v54_vfs.mounts
                if v54_m.path is v54_res.mount_path then
                    set v54_mounts to push(v54_mounts, new_mount(v54_m.path, v54_mk.fs))
                else
                    set v54_mounts to push(v54_mounts, v54_m)
                end
            end
            set v54_vfs.mounts to v54_mounts
            give back {ok: yes, fs: v54_vfs, path: v54_norm, reason: "ok"}
        end
        give back fs_mkdir_p(v54_vfs, v54_norm)
    end

    to vfs_write_file(v55_vfs, v55_path, v55_data)
        set v55_norm to normalize_path(v55_path)
        set v55_res to resolve_mount(v55_vfs, v55_norm)
        if v55_res.mounted then
            set v55_wr to fs_write_file(v55_res.fs, v55_res.rel_path, v55_data, 420)
            if v55_wr.ok is no then
                give back {ok: no, fs: v55_vfs, reason: v55_wr.reason, path: v55_norm}
            end
            set v55_mounts to []
            for each v55_m in v55_vfs.mounts
                if v55_m.path is v55_res.mount_path then
                    set v55_mounts to push(v55_mounts, new_mount(v55_m.path, v55_wr.fs))
                else
                    set v55_mounts to push(v55_mounts, v55_m)
                end
            end
            set v55_vfs.mounts to v55_mounts
            give back {ok: yes, fs: v55_vfs, path: v55_norm, inode: v55_wr.inode, reason: "ok"}
        end
        give back fs_write_file(v55_vfs, v55_norm, v55_data, 420)
    end

    to vfs_unlink(v66_vfs, v66_path)
        set v66_norm to normalize_path(v66_path)
        set v66_res to resolve_mount(v66_vfs, v66_norm)
        if v66_res.mounted then
            set v66_rm to fs_unlink(v66_res.fs, v66_res.rel_path)
            if v66_rm.ok is no then
                give back {ok: no, fs: v66_vfs, reason: v66_rm.reason, path: v66_norm}
            end
            set v66_mounts to []
            for each v66_m in v66_vfs.mounts
                if v66_m.path is v66_res.mount_path then
                    set v66_mounts to push(v66_mounts, new_mount(v66_m.path, v66_rm.fs))
                else
                    set v66_mounts to push(v66_mounts, v66_m)
                end
            end
            set v66_vfs.mounts to v66_mounts
            give back {ok: yes, fs: v66_vfs, path: v66_norm, reason: "ok"}
        end
        give back fs_unlink(v66_vfs, v66_norm)
    end

    to vfs_mkdev(v67_vfs, v67_path, v67_target)
        set v67_norm to normalize_path(v67_path)
        set v67_res to resolve_mount(v67_vfs, v67_norm)
        if v67_res.mounted then
            set v67_mk to fs_mkdev(v67_res.fs, v67_res.rel_path, v67_target, 438)
            if v67_mk.ok is no then
                give back {ok: no, fs: v67_vfs, reason: v67_mk.reason, path: v67_norm}
            end
            set v67_mounts to []
            for each v67_m in v67_vfs.mounts
                if v67_m.path is v67_res.mount_path then
                    set v67_mounts to push(v67_mounts, new_mount(v67_m.path, v67_mk.fs))
                else
                    set v67_mounts to push(v67_mounts, v67_m)
                end
            end
            set v67_vfs.mounts to v67_mounts
            give back {ok: yes, fs: v67_vfs, path: v67_norm, inode: v67_mk.inode, reason: "ok"}
        end
        give back fs_mkdev(v67_vfs, v67_norm, v67_target, 438)
    end

    to vfs_read_file(v56_vfs, v56_path)
        set v56_norm to normalize_path(v56_path)
        set v56_res to resolve_mount(v56_vfs, v56_norm)
        if v56_res.mounted then
            give back fs_read_file(v56_res.fs, v56_res.rel_path)
        end
        give back fs_read_file(v56_vfs, v56_norm)
    end

    to vfs_lookup(v57_vfs, v57_path)
        give back fs_lookup_any(v57_vfs, v57_path)
    end

    to vfs_list(v58_vfs, v58_path)
        set v58_norm to normalize_path(v58_path)
        set v58_res to resolve_mount(v58_vfs, v58_norm)
        if v58_res.mounted then
            give back fs_list(v58_res.fs, v58_res.rel_path)
        end
        give back fs_list(v58_vfs, v58_norm)
    end

    to vfs_open(v59_vfs, v59_path, v59_flags)
        set v59_norm to normalize_path(v59_path)
        set v59_res to resolve_mount(v59_vfs, v59_norm)
        if v59_res.mounted then
            set v59_lookup to fs_lookup(v59_res.fs, v59_res.rel_path)
            if v59_lookup.ok is no then
                give back {ok: no, fs: v59_vfs, reason: v59_lookup.reason, path: v59_norm}
            end
            set v59_alloc to fd_alloc(v59_vfs.fds, v59_norm, v59_flags)
            if v59_alloc.ok is no then
                give back {ok: no, fs: v59_vfs, reason: v59_alloc.reason}
            end
            set v59_vfs.fds to v59_alloc.table
            set v59_vfs.stat_opens to v59_vfs.stat_opens + 1
            give back {ok: yes, fs: v59_vfs, fd: v59_alloc.fd, path: v59_norm, reason: "ok"}
        end
        give back fs_open(v59_vfs, v59_norm, v59_flags)
    end

    to vfs_close(v60_vfs, v60_fd)
        give back fs_close(v60_vfs, v60_fd)
    end

    to vfs_read_fd(v61_vfs, v61_fd, v61_len)
        set v61_got to fd_get(v61_vfs.fds, v61_fd)
        if v61_got.ok is no then
            give back {ok: no, fs: v61_vfs, reason: v61_got.reason}
        end
        set v61_entry to v61_got.entry
        set v61_res to resolve_mount(v61_vfs, v61_entry.path)
        if v61_res.mounted then
            set v61_read to fs_read_file(v61_res.fs, v61_res.rel_path)
            if v61_read.ok is no then
                give back {ok: no, fs: v61_vfs, reason: v61_read.reason}
            end
            set v61_data to v61_read.data
            set v61_total to str_len(v61_data)
            set v61_off to v61_entry.offset
            if v61_off >= v61_total then
                give back {ok: yes, fs: v61_vfs, data: "", eof: yes, reason: "ok"}
            end
            set v61_take to v61_len
            if v61_take < 0 then
                set v61_take to v61_total - v61_off
            end
            if v61_off + v61_take > v61_total then
                set v61_take to v61_total - v61_off
            end
            set v61_chunk to str_slice(v61_data, v61_off, v61_take)
            set v61_bumped to fd_set_offset(v61_vfs.fds, v61_fd, v61_off + v61_take)
            set v61_vfs.fds to v61_bumped.table
            set v61_vfs.stat_reads to v61_vfs.stat_reads + 1
            give back {ok: yes, fs: v61_vfs, data: v61_chunk, eof: no, reason: "ok"}
        end
        give back fs_read_fd(v61_vfs, v61_fd, v61_len)
    end

    to vfs_write_fd(v62_vfs, v62_fd, v62_data)
        set v62_got to fd_get(v62_vfs.fds, v62_fd)
        if v62_got.ok is no then
            give back {ok: no, fs: v62_vfs, reason: v62_got.reason}
        end
        set v62_entry to v62_got.entry
        set v62_res to resolve_mount(v62_vfs, v62_entry.path)
        if v62_res.mounted then
            if v62_entry.flags is O_READ then
                give back {ok: no, fs: v62_vfs, reason: "not_writable"}
            end
            set v62_existing to fs_read_file(v62_res.fs, v62_res.rel_path)
            set v62_base to ""
            if v62_existing.ok is yes then
                set v62_base to v62_existing.data
            end
            set v62_new_data to v62_base
            if v62_entry.flags is O_APPEND then
                set v62_new_data to v62_base + v62_data
            else
                if v62_entry.offset is 0 then
                    set v62_new_data to v62_data
                else
                    set v62_head to str_slice(v62_base, 0, v62_entry.offset)
                    set v62_new_data to v62_head + v62_data
                end
            end
            set v62_written to fs_write_file(v62_res.fs, v62_res.rel_path, v62_new_data, 420)
            if v62_written.ok is no then
                give back {ok: no, fs: v62_vfs, reason: v62_written.reason}
            end
            set v62_mounts to []
            for each v62_m in v62_vfs.mounts
                if v62_m.path is v62_res.mount_path then
                    set v62_mounts to push(v62_mounts, new_mount(v62_m.path, v62_written.fs))
                else
                    set v62_mounts to push(v62_mounts, v62_m)
                end
            end
            set v62_vfs.mounts to v62_mounts
            set v62_new_off to str_len(v62_new_data)
            set v62_bumped to fd_set_offset(v62_vfs.fds, v62_fd, v62_new_off)
            set v62_vfs.fds to v62_bumped.table
            set v62_vfs.stat_writes to v62_vfs.stat_writes + 1
            give back {ok: yes, fs: v62_vfs, size: str_len(v62_data), reason: "ok"}
        end
        give back fs_write_fd(v62_vfs, v62_fd, v62_data)
    end

    to make_vfs()
        give back vfs_new()
    end

    to vfs_new_default()
        give back vfs_new()
    end

    to make_vfs_default()
        give back vfs_new()
    end

    to fs_mounted(v63_vfs, v63_path)
        set v63_res to resolve_mount(v63_vfs, v63_path)
        give back v63_res.mounted
    end

    to fs_stat(v64_vfs, v64_path)
        set v64_res to vfs_lookup(v64_vfs, v64_path)
        if v64_res.ok is no then
            give back {ok: no, reason: v64_res.reason}
        end
        set v64_inode to v64_res.inode
        give back {ok: yes, kind: v64_inode.kind, name: v64_inode.name, size: v64_inode.size, mode: v64_inode.mode, reason: "ok"}
    end

    to vfs_stat(v68_vfs, v68_path)
        give back fs_stat(v68_vfs, v68_path)
    end

    export all
end
