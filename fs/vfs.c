#include "vfs.h"

#include "heap.h"
#include "memutil.h"
#include "ramfs.h"

static size_t copy_string(char *destination, size_t capacity,
                          const char *source)
{
    size_t index = 0;

    if (destination == 0 || capacity == 0) {
        return 0;
    }

    if (source != 0) {
        while (source[index] != '\0' && index + 1 < capacity) {
            destination[index] = source[index];
            ++index;
        }
    }

    destination[index] = '\0';
    return index;
}

size_t vfs_strlen(const char *text)
{
    size_t length = 0;

    if (text == 0) {
        return 0;
    }

    while (text[length] != '\0') {
        ++length;
    }

    return length;
}

int vfs_streq(const char *left, const char *right)
{
    size_t index = 0;

    if (left == 0 || right == 0) {
        return 0;
    }

    while (left[index] != '\0' && right[index] != '\0') {
        if (left[index] != right[index]) {
            return 0;
        }
        ++index;
    }

    return left[index] == right[index];
}

static int starts_with(const char *text, const char *prefix)
{
    size_t index = 0;

    while (prefix[index] != '\0') {
        if (text[index] != prefix[index]) {
            return 0;
        }
        ++index;
    }

    return 1;
}

int vfs_normalize_path(const char *path, char *out)
{
    char work[VFS_PATH_MAX];
    char segments[VFS_MAX_SEGMENTS][VFS_NAME_MAX];
    int count = 0;
    size_t input = 0;
    size_t output = 0;

    if (out == 0) {
        return -1;
    }

    if (path == 0 || path[0] == '\0') {
        copy_string(out, VFS_PATH_MAX, "/");
        return 0;
    }

    if (path[0] != '/') {
        work[output++] = '/';
    }

    while (path[input] != '\0' && output + 1 < sizeof(work)) {
        work[output++] = path[input++];
    }
    work[output] = '\0';

    input = 0;
    while (work[input] != '\0') {
        size_t start;
        size_t length;

        while (work[input] == '/') {
            ++input;
        }
        if (work[input] == '\0') {
            break;
        }

        start = input;
        while (work[input] != '\0' && work[input] != '/') {
            ++input;
        }
        length = input - start;

        if (length == 1 && work[start] == '.') {
            continue;
        }
        if (length == 2 && work[start] == '.' && work[start + 1] == '.') {
            if (count > 0) {
                --count;
            }
            continue;
        }

        if (count >= VFS_MAX_SEGMENTS) {
            return -1;
        }
        if (length >= VFS_NAME_MAX) {
            length = VFS_NAME_MAX - 1;
        }

        memcpy(segments[count], work + start, length);
        segments[count][length] = '\0';
        ++count;
    }

    if (count == 0) {
        copy_string(out, VFS_PATH_MAX, "/");
        return 0;
    }

    output = 0;
    for (int index = 0; index < count; ++index) {
        size_t length = vfs_strlen(segments[index]);

        if (output + 1 < VFS_PATH_MAX) {
            out[output++] = '/';
        }
        if (output + length >= VFS_PATH_MAX) {
            length = VFS_PATH_MAX - 1 - output;
        }
        memcpy(out + output, segments[index], length);
        output += length;
    }
    out[output] = '\0';

    return 0;
}

int vfs_path_split(const char *path, char *parent, char *name)
{
    char normalized[VFS_PATH_MAX];
    size_t length;
    size_t split;

    if (vfs_normalize_path(path, normalized) != 0) {
        return -1;
    }

    length = vfs_strlen(normalized);
    if (length == 0 || vfs_streq(normalized, "/")) {
        copy_string(parent, VFS_PATH_MAX, "/");
        copy_string(name, VFS_NAME_MAX, "/");
        return -1;
    }

    split = length;
    while (split > 0 && normalized[split - 1] != '/') {
        --split;
    }

    copy_string(name, VFS_NAME_MAX, normalized + split);

    if (split == 1) {
        copy_string(parent, VFS_PATH_MAX, "/");
    } else {
        size_t parent_length = split - 1;

        if (parent_length >= VFS_PATH_MAX) {
            parent_length = VFS_PATH_MAX - 1;
        }
        memcpy(parent, normalized, parent_length);
        parent[parent_length] = '\0';
    }

    return 0;
}

struct vfs_node *vfs_node_create(const char *name, enum vfs_node_type type,
                                 uint32_t mode)
{
    struct vfs_node *node = (struct vfs_node *)kzalloc(sizeof(*node));

    if (node == 0) {
        return 0;
    }

    copy_string(node->name, VFS_NAME_MAX, name);
    node->type = type;
    node->mode = mode;

    return node;
}

int vfs_node_add_child(struct vfs_node *parent, struct vfs_node *child)
{
    struct vfs_node *cursor;

    if (parent == 0 || child == 0 || parent->type != VFS_NODE_DIR) {
        return -1;
    }
    if (vfs_node_find_child(parent, child->name) != 0) {
        return -1;
    }

    child->parent = parent;
    child->next_sibling = 0;

    if (parent->first_child == 0) {
        parent->first_child = child;
        return 0;
    }

    cursor = parent->first_child;
    while (cursor->next_sibling != 0) {
        cursor = cursor->next_sibling;
    }
    cursor->next_sibling = child;

    return 0;
}

struct vfs_node *vfs_node_find_child(struct vfs_node *parent,
                                     const char *name)
{
    struct vfs_node *cursor;

    if (parent == 0 || parent->type != VFS_NODE_DIR) {
        return 0;
    }

    cursor = parent->first_child;
    while (cursor != 0) {
        if (vfs_streq(cursor->name, name)) {
            return cursor;
        }
        cursor = cursor->next_sibling;
    }

    return 0;
}

struct vfs_node *vfs_node_lookup(struct vfs_node *root, const char *path)
{
    char normalized[VFS_PATH_MAX];
    char segment[VFS_NAME_MAX];
    struct vfs_node *current = root;
    size_t index = 0;

    if (root == 0 || vfs_normalize_path(path, normalized) != 0) {
        return 0;
    }
    if (vfs_streq(normalized, "/")) {
        return root;
    }

    while (normalized[index] != '\0') {
        size_t start;
        size_t length;

        while (normalized[index] == '/') {
            ++index;
        }
        if (normalized[index] == '\0') {
            break;
        }

        start = index;
        while (normalized[index] != '\0' && normalized[index] != '/') {
            ++index;
        }
        length = index - start;
        if (length >= VFS_NAME_MAX) {
            return 0;
        }

        memcpy(segment, normalized + start, length);
        segment[length] = '\0';

        {
            struct vfs_node *directory = current;

            current = vfs_node_find_child(directory, segment);
            if (current == 0 && directory->ops != 0 &&
                directory->ops->lookup != 0) {
                if (directory->ops->lookup(directory, segment) == 0) {
                    current = vfs_node_find_child(directory, segment);
                }
            }
        }
        if (current == 0) {
            return 0;
        }
    }

    return current;
}

int vfs_node_set_data(struct vfs_node *node, const void *data, uint32_t length)
{
    uint8_t *buffer;

    if (node == 0) {
        return -1;
    }
    if (length == 0) {
        node->size = 0;
        return 0;
    }

    buffer = (uint8_t *)kmalloc(length);
    if (buffer == 0) {
        return -1;
    }

    memcpy(buffer, data, length);
    node->data = buffer;
    node->capacity = length;
    node->size = length;

    return 0;
}

int vfs_node_read_data(struct vfs_node *node, uint64_t offset, void *buffer,
                       uint32_t length, uint32_t *out_length)
{
    uint32_t available;

    if (node == 0 || buffer == 0 || out_length == 0) {
        return -1;
    }
    if (offset >= node->size) {
        *out_length = 0;
        return 0;
    }

    available = (uint32_t)(node->size - offset);
    if (length > available) {
        length = available;
    }

    memcpy(buffer, node->data + offset, length);
    *out_length = length;

    return 0;
}

int vfs_node_write_data(struct vfs_node *node, uint64_t offset,
                        const void *buffer, uint32_t length,
                        uint32_t *out_length)
{
    uint64_t end;
    uint32_t needed;
    uint32_t new_capacity;
    uint8_t *grown;

    if (node == 0 || out_length == 0) {
        return -1;
    }
    if (length == 0) {
        *out_length = 0;
        return 0;
    }
    if (buffer == 0) {
        return -1;
    }

    end = offset + length;
    if (end > 0x7FFFFFFFULL) {
        return -1;
    }

    needed = (uint32_t)end;
    if (needed > node->capacity) {
        new_capacity = (needed + 255u) & ~255u;
        grown = (uint8_t *)kmalloc(new_capacity);
        if (grown == 0) {
            return -1;
        }
        memset(grown, 0, new_capacity);
        if (node->data != 0 && node->size > 0) {
            uint64_t copy = node->size;

            if (copy > new_capacity) {
                copy = new_capacity;
            }
            memcpy(grown, node->data, (size_t)copy);
        }
        node->data = grown;
        node->capacity = new_capacity;
    }

    memcpy(node->data + offset, buffer, length);
    if (end > node->size) {
        node->size = end;
    }
    *out_length = length;

    return 0;
}

int vfs_node_truncate_data(struct vfs_node *node, uint64_t size)
{
    if (node == 0) {
        return -1;
    }
    if (size > 0x7FFFFFFFULL) {
        return -1;
    }

    if (size > node->size && size > node->capacity) {
        uint8_t *grown;
        uint32_t new_capacity = ((uint32_t)size + 255u) & ~255u;

        grown = (uint8_t *)kmalloc(new_capacity);
        if (grown == 0) {
            return -1;
        }
        memset(grown, 0, new_capacity);
        if (node->data != 0 && node->size > 0) {
            memcpy(grown, node->data, (size_t)node->size);
        }
        node->data = grown;
        node->capacity = new_capacity;
    }

    if (size > node->size && size <= node->capacity) {
        memset(node->data + node->size, 0, (size_t)(size - node->size));
    }

    node->size = size;
    return 0;
}

void vfs_init(struct vfs *vfs, const char *name)
{
    if (vfs == 0) {
        return;
    }

    memset(vfs, 0, sizeof(*vfs));
    copy_string(vfs->name, sizeof(vfs->name), name);
    vfs->root = vfs_node_create("/", VFS_NODE_DIR, 0755u);
    if (vfs->root != 0) {
        vfs->root->ops = ramfs_ops();
    }
    vfs->next_inode = 1;
}

struct vfs_node *vfs_root(struct vfs *vfs)
{
    if (vfs == 0) {
        return 0;
    }

    return vfs->root;
}

static const struct vfs_mount *resolve_mount(struct vfs *vfs,
                                             const char *normalized,
                                             struct vfs_node **root,
                                             const char **relative,
                                             const struct vfs_ops **ops)
{
    const struct vfs_mount *best = 0;
    size_t best_length = 0;

    for (uint32_t index = 0; index < VFS_MAX_MOUNTS; ++index) {
        const struct vfs_mount *mount = &vfs->mounts[index];
        size_t length;

        if (mount->used == 0) {
            continue;
        }
        if (vfs_streq(mount->path, "/")) {
            continue;
        }

        length = vfs_strlen(mount->path);
        if (vfs_streq(normalized, mount->path) ||
            (starts_with(normalized, mount->path) &&
             normalized[length] == '/')) {
            if (length > best_length) {
                best = mount;
                best_length = length;
            }
        }
    }

    if (best == 0) {
        *root = vfs->root;
        *relative = normalized;
        *ops = 0;
        return 0;
    }

    *root = best->root;
    if (vfs_streq(normalized, best->path)) {
        *relative = "/";
    } else {
        *relative = normalized + best_length;
    }
    *ops = best->ops;

    return best;
}

int vfs_mount(struct vfs *vfs, const char *path, struct vfs_node *root,
              const char *type, int writable, const struct vfs_ops *ops)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_mount *slot = 0;

    if (vfs == 0 || root == 0) {
        return -1;
    }
    if (vfs_normalize_path(path, normalized) != 0) {
        return -1;
    }

    if (!vfs_streq(normalized, "/")) {
        if (vfs_mkdir_p(vfs, normalized, 0755u) != 0) {
            return -1;
        }
    }

    for (uint32_t index = 0; index < VFS_MAX_MOUNTS; ++index) {
        if (vfs->mounts[index].used != 0 &&
            vfs_streq(vfs->mounts[index].path, normalized)) {
            slot = &vfs->mounts[index];
            break;
        }
        if (slot == 0 && vfs->mounts[index].used == 0) {
            slot = &vfs->mounts[index];
        }
    }

    if (slot == 0) {
        return -1;
    }

    memset(slot, 0, sizeof(*slot));
    slot->used = 1;
    slot->writable = writable;
    copy_string(slot->path, VFS_PATH_MAX, normalized);
    slot->type = type;
    slot->ops = ops;
    slot->root = root;
    vfs->stats.mounts++;

    return 0;
}

int vfs_mounted(struct vfs *vfs, const char *path)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_node *root;
    const char *relative;
    const struct vfs_ops *ops;

    if (vfs == 0 || vfs_normalize_path(path, normalized) != 0) {
        return 0;
    }

    return resolve_mount(vfs, normalized, &root, &relative, &ops) != 0;
}

struct vfs_node *vfs_lookup(struct vfs *vfs, const char *path)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_node *root;
    const char *relative;
    const struct vfs_ops *ops;

    if (vfs == 0 || vfs_normalize_path(path, normalized) != 0) {
        return 0;
    }

    (void)resolve_mount(vfs, normalized, &root, &relative, &ops);
    return vfs_node_lookup(root, relative);
}

int vfs_mkdir(struct vfs *vfs, const char *path, uint32_t mode)
{
    char normalized[VFS_PATH_MAX];
    char parent_path[VFS_PATH_MAX];
    char name[VFS_NAME_MAX];
    struct vfs_node *root;
    struct vfs_node *parent;
    struct vfs_node *existing;
    struct vfs_node *node;
    const char *relative;
    const struct vfs_ops *ops;
    const struct vfs_mount *mount;

    if (vfs == 0 || vfs_normalize_path(path, normalized) != 0) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return 0;
    }

    mount = resolve_mount(vfs, normalized, &root, &relative, &ops);
    if (mount != 0 && mount->writable == 0) {
        return -1;
    }
    if (vfs_streq(relative, "/")) {
        return 0;
    }

    if (vfs_path_split(relative, parent_path, name) != 0) {
        return -1;
    }

    parent = vfs_node_lookup(root, parent_path);
    if (parent == 0 || parent->type != VFS_NODE_DIR) {
        return -1;
    }

    existing = vfs_node_find_child(parent, name);
    if (existing != 0) {
        return existing->type == VFS_NODE_DIR ? 0 : -1;
    }

    node = vfs_node_create(name, VFS_NODE_DIR, mode);
    if (node == 0) {
        return -1;
    }
    node->ops = mount != 0 ? mount->ops : root->ops;
    if (vfs_node_add_child(parent, node) != 0) {
        return -1;
    }

    vfs->stats.mkdirs++;
    return 0;
}

int vfs_mkdir_p(struct vfs *vfs, const char *path, uint32_t mode)
{
    char normalized[VFS_PATH_MAX];
    char current[VFS_PATH_MAX];
    size_t index = 0;
    size_t output = 0;

    if (vfs == 0 || vfs_normalize_path(path, normalized) != 0) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return 0;
    }

    current[output++] = '/';
    current[output] = '\0';

    while (normalized[index] != '\0') {
        size_t start;
        size_t length;

        while (normalized[index] == '/') {
            ++index;
        }
        if (normalized[index] == '\0') {
            break;
        }

        start = index;
        while (normalized[index] != '\0' && normalized[index] != '/') {
            ++index;
        }
        length = index - start;
        if (length + output + 2 >= VFS_PATH_MAX) {
            return -1;
        }

        if (output > 1) {
            current[output++] = '/';
        }
        memcpy(current + output, normalized + start, length);
        output += length;
        current[output] = '\0';

        {
            struct vfs_node *existing = vfs_lookup(vfs, current);

            if (existing != 0) {
                if (existing->type != VFS_NODE_DIR) {
                    return -1;
                }
                continue;
            }
        }

        if (vfs_mkdir(vfs, current, mode) != 0) {
            return -1;
        }
    }

    return 0;
}

int vfs_create(struct vfs *vfs, const char *path, uint32_t mode)
{
    char normalized[VFS_PATH_MAX];
    char parent_path[VFS_PATH_MAX];
    char name[VFS_NAME_MAX];
    struct vfs_node *root;
    struct vfs_node *parent;
    struct vfs_node *existing;
    struct vfs_node *node;
    const char *relative;
    const struct vfs_ops *ops;
    const struct vfs_mount *mount;

    if (vfs == 0 || vfs_normalize_path(path, normalized) != 0) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return -1;
    }

    mount = resolve_mount(vfs, normalized, &root, &relative, &ops);
    if (mount != 0 && mount->writable == 0) {
        return -1;
    }

    if (vfs_path_split(relative, parent_path, name) != 0) {
        return -1;
    }

    parent = vfs_node_lookup(root, parent_path);
    if (parent == 0 || parent->type != VFS_NODE_DIR) {
        return -1;
    }

    existing = vfs_node_find_child(parent, name);
    if (existing != 0) {
        return existing->type == VFS_NODE_DIR ? -1 : 0;
    }

    node = vfs_node_create(name, VFS_NODE_FILE, mode);
    if (node == 0) {
        return -1;
    }
    node->ops = mount != 0 ? mount->ops : root->ops;
    if (vfs_node_add_child(parent, node) != 0) {
        return -1;
    }

    vfs->stats.creates++;
    return 0;
}

int vfs_write_file(struct vfs *vfs, const char *path, const void *data,
                   uint32_t length)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_node *node;
    struct vfs_node *mount_root;
    const char *relative;
    const struct vfs_ops *mount_ops;
    const struct vfs_mount *mount;
    uint32_t written = 0;

    if (vfs == 0 || vfs_normalize_path(path, normalized) != 0) {
        return -1;
    }

    node = vfs_lookup(vfs, normalized);
    if (node == 0) {
        if (vfs_create(vfs, normalized, 0644u) != 0) {
            return -1;
        }
        node = vfs_lookup(vfs, normalized);
    }
    if (node == 0 || node->type == VFS_NODE_DIR) {
        return -1;
    }

    if (node->type != VFS_NODE_DEV) {
        mount = resolve_mount(vfs, normalized, &mount_root, &relative,
                              &mount_ops);
        if (mount != 0 && mount->writable == 0) {
            return -1;
        }
    }

    if (node->ops == 0 || node->ops->write == 0) {
        return -1;
    }

    if (node->type == VFS_NODE_FILE && node->ops->truncate != 0) {
        if (node->ops->truncate(node, 0) != 0) {
            return -1;
        }
    }

    if (node->ops->write(node, 0, data, length, &written) != 0) {
        return -1;
    }

    vfs->stats.writes++;
    return written == length ? 0 : -1;
}

int vfs_read_file(struct vfs *vfs, const char *path, void *buffer,
                  uint32_t capacity, uint32_t *out_length)
{
    struct vfs_node *node;
    uint32_t read_length = 0;

    if (out_length == 0) {
        return -1;
    }
    *out_length = 0;

    node = vfs_lookup(vfs, path);
    if (node == 0 || node->type == VFS_NODE_DIR) {
        return -1;
    }
    if (node->ops == 0 || node->ops->read == 0) {
        return -1;
    }
    if (node->ops->read(node, 0, buffer, capacity, &read_length) != 0) {
        return -1;
    }

    vfs->stats.reads++;
    *out_length = read_length;
    return 0;
}

int vfs_list(struct vfs *vfs, const char *path, struct vfs_dirent *entries,
             uint32_t capacity, uint32_t *out_count)
{
    struct vfs_node *node;
    struct vfs_node *cursor;
    uint32_t count = 0;

    if (out_count == 0) {
        return -1;
    }
    *out_count = 0;

    node = vfs_lookup(vfs, path);
    if (node == 0 || node->type != VFS_NODE_DIR) {
        return -1;
    }
    if (node->ops != 0 && node->ops->readdir != 0) {
        if (node->ops->readdir(node) != 0) {
            return -1;
        }
    }

    cursor = node->first_child;
    while (cursor != 0) {
        if (entries != 0 && count < capacity) {
            copy_string(entries[count].name, VFS_NAME_MAX, cursor->name);
            entries[count].type = cursor->type;
            entries[count].size = cursor->size;
        }
        ++count;
        cursor = cursor->next_sibling;
    }

    *out_count = count;
    return 0;
}

int vfs_unlink(struct vfs *vfs, const char *path)
{
    char normalized[VFS_PATH_MAX];
    char parent_path[VFS_PATH_MAX];
    char name[VFS_NAME_MAX];
    struct vfs_node *root;
    struct vfs_node *parent;
    struct vfs_node *target;
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    const char *relative;
    const struct vfs_ops *ops;
    const struct vfs_mount *mount;

    if (vfs == 0 || vfs_normalize_path(path, normalized) != 0) {
        return -1;
    }
    if (vfs_streq(normalized, "/")) {
        return -1;
    }

    mount = resolve_mount(vfs, normalized, &root, &relative, &ops);
    if (mount != 0 && mount->writable == 0) {
        return -1;
    }

    if (vfs_path_split(relative, parent_path, name) != 0) {
        return -1;
    }

    parent = vfs_node_lookup(root, parent_path);
    if (parent == 0 || parent->type != VFS_NODE_DIR) {
        return -1;
    }

    target = vfs_node_find_child(parent, name);
    if (target == 0) {
        return -1;
    }
    if (target->type == VFS_NODE_DIR && target->first_child != 0) {
        return -1;
    }

    if (target->ops != 0 && target->ops->remove != 0) {
        if (target->ops->remove(target) != 0) {
            return -1;
        }
    }

    cursor = parent->first_child;
    while (cursor != 0 && cursor != target) {
        previous = cursor;
        cursor = cursor->next_sibling;
    }
    if (cursor == 0) {
        return -1;
    }

    if (previous == 0) {
        parent->first_child = target->next_sibling;
    } else {
        previous->next_sibling = target->next_sibling;
    }
    target->parent = 0;
    target->next_sibling = 0;

    vfs->stats.unlinks++;
    return 0;
}

int vfs_stat(struct vfs *vfs, const char *path, struct vfs_stat *out)
{
    struct vfs_node *node;

    if (out == 0) {
        return -1;
    }

    node = vfs_lookup(vfs, path);
    if (node == 0) {
        return -1;
    }

    out->type = node->type;
    out->mode = node->mode;
    out->size = node->size;

    return 0;
}

int vfs_open(struct vfs *vfs, const char *path, uint32_t flags, int *out_fd)
{
    char normalized[VFS_PATH_MAX];
    struct vfs_node *node;
    struct vfs_node *mount_root;
    const char *relative;
    const struct vfs_ops *mount_ops;
    const struct vfs_mount *mount;
    int slot = -1;

    if (vfs == 0 || out_fd == 0) {
        return -1;
    }
    if (flags > VFS_O_APPEND) {
        return -1;
    }
    if (vfs_normalize_path(path, normalized) != 0) {
        return -1;
    }

    node = vfs_lookup(vfs, normalized);
    if (node == 0) {
        if (flags == VFS_O_READ) {
            return -1;
        }
        if (vfs_create(vfs, normalized, 0644u) != 0) {
            return -1;
        }
        node = vfs_lookup(vfs, normalized);
    }
    if (node == 0 || node->type == VFS_NODE_DIR) {
        return -1;
    }

    if (flags != VFS_O_READ && node->type != VFS_NODE_DEV) {
        mount = resolve_mount(vfs, normalized, &mount_root, &relative,
                              &mount_ops);
        if (mount != 0 && mount->writable == 0) {
            return -1;
        }
    }

    for (uint32_t index = 0; index < VFS_MAX_FDS; ++index) {
        if (vfs->fds[index].used == 0) {
            slot = (int)index;
            break;
        }
    }
    if (slot < 0) {
        return -1;
    }

    memset(&vfs->fds[slot], 0, sizeof(vfs->fds[slot]));
    vfs->fds[slot].used = 1;
    copy_string(vfs->fds[slot].path, VFS_PATH_MAX, normalized);
    vfs->fds[slot].flags = flags;
    vfs->fds[slot].offset = flags == VFS_O_APPEND ? node->size : 0;
    vfs->stats.opens++;
    *out_fd = slot;

    return 0;
}

int vfs_close(struct vfs *vfs, int fd)
{
    if (vfs == 0 || fd < 0 || fd >= VFS_MAX_FDS) {
        return -1;
    }
    if (vfs->fds[fd].used == 0) {
        return -1;
    }

    vfs->fds[fd].used = 0;
    vfs->stats.closes++;
    return 0;
}

int vfs_read_fd(struct vfs *vfs, int fd, void *buffer, uint32_t length,
                uint32_t *out_length)
{
    struct vfs_node *node;
    uint32_t read_length = 0;

    if (vfs == 0 || out_length == 0 || fd < 0 || fd >= VFS_MAX_FDS) {
        return -1;
    }
    *out_length = 0;
    if (vfs->fds[fd].used == 0 || vfs->fds[fd].flags == VFS_O_WRITE) {
        return -1;
    }

    node = vfs_lookup(vfs, vfs->fds[fd].path);
    if (node == 0 || node->ops == 0 || node->ops->read == 0) {
        return -1;
    }
    if (node->ops->read(node, vfs->fds[fd].offset, buffer, length,
                        &read_length) != 0) {
        return -1;
    }

    vfs->fds[fd].offset += read_length;
    vfs->stats.reads++;
    *out_length = read_length;

    return 0;
}

int vfs_write_fd(struct vfs *vfs, int fd, const void *buffer, uint32_t length,
                 uint32_t *out_length)
{
    struct vfs_node *node;
    struct vfs_node *mount_root;
    const char *relative;
    const struct vfs_ops *mount_ops;
    const struct vfs_mount *mount;
    uint32_t written = 0;

    if (vfs == 0 || out_length == 0 || fd < 0 || fd >= VFS_MAX_FDS) {
        return -1;
    }
    *out_length = 0;
    if (vfs->fds[fd].used == 0 || vfs->fds[fd].flags == VFS_O_READ) {
        return -1;
    }

    node = vfs_lookup(vfs, vfs->fds[fd].path);
    if (node == 0 || node->ops == 0 || node->ops->write == 0) {
        return -1;
    }

    if (node->type != VFS_NODE_DEV) {
        mount = resolve_mount(vfs, vfs->fds[fd].path, &mount_root, &relative,
                              &mount_ops);
        if (mount != 0 && mount->writable == 0) {
            return -1;
        }
    }

    if (vfs->fds[fd].flags == VFS_O_APPEND) {
        vfs->fds[fd].offset = node->size;
    }

    if (node->ops->write(node, vfs->fds[fd].offset, buffer, length,
                         &written) != 0) {
        return -1;
    }

    vfs->fds[fd].offset += written;
    vfs->stats.writes++;
    *out_length = written;

    return 0;
}

int vfs_seek(struct vfs *vfs, int fd, uint64_t offset)
{
    if (vfs == 0 || fd < 0 || fd >= VFS_MAX_FDS) {
        return -1;
    }
    if (vfs->fds[fd].used == 0) {
        return -1;
    }

    vfs->fds[fd].offset = offset;
    return 0;
}
