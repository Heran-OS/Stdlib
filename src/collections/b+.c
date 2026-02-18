// C Program to Implement B+ Tree
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

#define MIN_DEGREE                                         \
    3 // Minimum degree (defines the range for number of
      // keys)

typedef struct Node {
    // Array of keys
    int* keys;
    // Minimum degree (defines the range for number of keys)
    int t;
    // Array of child pointers
    struct Node** children;
    // Current number of keys
    int n;
    // To determine whether the node is leaf or not
    bool leaf;
    // Pointer to next leaf node
    struct Node* next;
} Node;

typedef struct BTree {
    // Pointer to root node
    Node* root;
    // Minimum degree
    int t;
} BTree;

// Function to create a new B+ tree node
Node* createNode(int t, bool leaf)
{
    Node* newNode = (Node*)malloc(sizeof(Node));
    newNode->t = t;
    newNode->leaf = leaf;
    newNode->keys = (int*)malloc((2 * t - 1) * sizeof(int));
    newNode->children
        = (Node**)malloc((2 * t) * sizeof(Node*));
    newNode->n = 0;
    newNode->next = NULL;
    return newNode;
}

// Function to create a new B+ tree
BTree* createBTree(int t)
{
    BTree* btree = (BTree*)malloc(sizeof(BTree));
    btree->t = t;
    btree->root = createNode(t, true);
    return btree;
}

// Function to display the B+ tree and print its keys
void display(Node* node)
{
    if (node == NULL)
        return;
    int i;
    for (i = 0; i < node->n; i++) {
        if (!node->leaf) {
            display(node->children[i]);
        }
        printf("%d ", node->keys[i]);
    }
    if (!node->leaf) {
        display(node->children[i]);
    }
}

// Function to search a key in the B+ tree
bool search(Node* node, int key)
{
    int i = 0;
    while (i < node->n && key > node->keys[i]) {
        i++;
    }
    if (i < node->n && key == node->keys[i]) {
        return true;
    }
    if (node->leaf) {
        return false;
    }
    return search(node->children[i], key);
}

// Function to split the child of a node during insertion
void splitChild(Node* parent, int i, Node* child)
{
    int t = child->t;
    Node* newChild = createNode(t, child->leaf);
    newChild->n = t - 1;

    for (int j = 0; j < t - 1; j++) {
        newChild->keys[j] = child->keys[j + t];
    }

    if (!child->leaf) {
        for (int j = 0; j < t; j++) {
            newChild->children[j] = child->children[j + t];
        }
    }

    child->n = t - 1;

    for (int j = parent->n; j >= i + 1; j--) {
        parent->children[j + 1] = parent->children[j];
    }
    parent->children[i + 1] = newChild;

    for (int j = parent->n - 1; j >= i; j--) {
        parent->keys[j + 1] = parent->keys[j];
    }
    parent->keys[i] = child->keys[t - 1];
    parent->n += 1;
}

// Function to insert a non-full node
void insertNonFull(Node* node, int key)
{
    int i = node->n - 1;

    if (node->leaf) {
        while (i >= 0 && node->keys[i] > key) {
            node->keys[i + 1] = node->keys[i];
            i--;
        }
        node->keys[i + 1] = key;
        node->n += 1;
    }
    else {
        while (i >= 0 && node->keys[i] > key) {
            i--;
        }
        i++;
        if (node->children[i]->n == 2 * node->t - 1) {
            splitChild(node, i, node->children[i]);
            if (node->keys[i] < key) {
                i++;
            }
        }
        insertNonFull(node->children[i], key);
    }
}

// Function to insert a key into the B+ tree
void insert(BTree* btree, int key)
{
    Node* root = btree->root;
    if (root->n == 2 * btree->t - 1) {
        Node* newRoot = createNode(btree->t, false);
        newRoot->children[0] = root;
        splitChild(newRoot, 0, root);
        insertNonFull(newRoot, key);
        btree->root = newRoot;
    }
    else {
        insertNonFull(root, key);
    }
}

// Function prototypes for helper functions used in
// deleteKey
void deleteKeyHelper(Node* node, int key);
int findKey(Node* node, int key);
void removeFromLeaf(Node* node, int idx);
int getPredecessor(Node* node, int idx);
void fill(Node* node, int idx);
void borrowFromPrev(Node* node, int idx);
void borrowFromNext(Node* node, int idx);
void merge(Node* node, int idx);

// Function for deleting a key from the B+ tree
void deleteKey(BTree* btree, int key)
{
    Node* root = btree->root;

    // Call a helper function to delete the key recursively
    deleteKeyHelper(root, key);

    // If root has no keys left and it has a child, make its
    // first child the new root
    if (root->n == 0 && !root->leaf) {
        btree->root = root->children[0];
        free(root);
    }
}

// Helper function to recursively delete a key from the B+
// tree
void deleteKeyHelper(Node* node, int key)
{
    int idx = findKey(
        node, key); // Find the index of the key in the node

    // If key is present in this node
    if (idx < node->n && node->keys[idx] == key) {
        if (node->leaf) {
            // If the node is a leaf, simply remove the key
            removeFromLeaf(node, idx);
        }
        else {
            // If the node is not a leaf, replace the key
            // with its predecessor/successor
            int predecessor = getPredecessor(node, idx);
            node->keys[idx] = predecessor;
            // Recursively delete the predecessor
            deleteKeyHelper(node->children[idx],
                            predecessor);
        }
    }
    else {
        // If the key is not present in this node, go down
        // the appropriate child
        if (node->leaf) {
            // Key not found in the tree
            printf("Key %d not found in the B+ tree.\n",
                   key);
            return;
        }

        bool isLastChild = (idx == node->n);

        // If the child where the key is supposed to be lies
        // has less than t keys, fill that child
        if (node->children[idx]->n < node->t) {
            fill(node, idx);
        }

        // If the last child has been merged, it must have
        // merged with the previous child

        // So, we need to recursively delete the key from
        // the previous child
        if (isLastChild && idx > node->n) {
            deleteKeyHelper(node->children[idx - 1], key);
        }
        else {
            deleteKeyHelper(node->children[idx], key);
        }
    }
}
// Function to find the index of a key in a node
int findKey(Node* node, int key)
{
    int idx = 0;
    while (idx < node->n && key > node->keys[idx]) {
        idx++;
    }
    return idx;
}

// Function to remove a key from a leaf node
void removeFromLeaf(Node* node, int idx)
{
    for (int i = idx + 1; i < node->n; ++i) {
        node->keys[i - 1] = node->keys[i];
    }
    node->n--;
}

// Function to get the predecessor of a key in a non-leaf
// node
int getPredecessor(Node* node, int idx)
{
    Node* curr = node->children[idx];
    while (!curr->leaf) {
        curr = curr->children[curr->n];
    }
    return curr->keys[curr->n - 1];
}

// Function to fill up the child node present at the idx-th
// position in the node node
void fill(Node* node, int idx)
{
    if (idx != 0 && node->children[idx - 1]->n >= node->t) {
        borrowFromPrev(node, idx);
    }
    else if (idx != node->n
             && node->children[idx + 1]->n >= node->t) {
        borrowFromNext(node, idx);
    }
    else {
        if (idx != node->n) {
            merge(node, idx);
        }
        else {
            merge(node, idx - 1);
        }
    }
}

// Function to borrow a key from the previous child and move
// it to the idx-th child
void borrowFromPrev(Node* node, int idx)
{
    Node* child = node->children[idx];
    Node* sibling = node->children[idx - 1];

    // Move all keys in child one step ahead
    for (int i = child->n - 1; i >= 0; --i) {
        child->keys[i + 1] = child->keys[i];
    }

    // If child is not a leaf, move its child pointers one
    // step ahead
    if (!child->leaf) {
        for (int i = child->n; i >= 0; --i) {
            child->children[i + 1] = child->children[i];
        }
    }

    // Setting child's first key equal to node's key[idx -
    // 1]
    child->keys[0] = node->keys[idx - 1];

    // Moving sibling's last child as child's first child
    if (!child->leaf) {
        child->children[0] = sibling->children[sibling->n];
    }

    // Moving the key from the sibling to the parent
    node->keys[idx - 1] = sibling->keys[sibling->n - 1];

    // Incrementing and decrementing the key counts of child
    // and sibling respectively
    child->n += 1;
    sibling->n -= 1;
}

// Function to borrow a key from the next child and move it
// to the idx-th child
void borrowFromNext(Node* node, int idx)
{
    Node* child = node->children[idx];
    Node* sibling = node->children[idx + 1];

    // Setting child's (t - 1)th key equal to node's
    // key[idx]
    child->keys[(child->n)] = node->keys[idx];

    // If child is not a leaf, move its child pointers one
    // step ahead
    if (!child->leaf) {
        child->children[(child->n) + 1]
            = sibling->children[0];
    }

    // Setting node's idx-th key equal to sibling's first
    // key
    node->keys[idx] = sibling->keys[0];

    // Moving all keys in sibling one step behind
    for (int i = 1; i < sibling->n; ++i) {
        sibling->keys[i - 1] = sibling->keys[i];
    }

    // If sibling is not a leaf, move its child pointers one
    // step behind
    if (!sibling->leaf) {
        for (int i = 1; i <= sibling->n; ++i) {
            sibling->children[i - 1] = sibling->children[i];
        }
    }

    // Incrementing and decrementing the key counts of child
    // and sibling respectively
    child->n += 1;
    sibling->n -= 1;
}

// Function to merge idx-th child of node with (idx + 1)-th
// child of node
void merge(Node* node, int idx)
{
    Node* child = node->children[idx];
    Node* sibling = node->children[idx + 1];

    // Pulling a key from the current node and inserting it
    // into (t-1)th position of child
    child->keys[child->n] = node->keys[idx];

    // If child is not a leaf, move its child pointers one
    // step ahead
    if (!child->leaf) {
        child->children[child->n + 1]
            = sibling->children[0];
    }

    // Copying the keys from sibling to child
    for (int i = 0; i < sibling->n; ++i) {
        child->keys[i + child->n + 1] = sibling->keys[i];
    }

    // If child is not a leaf, copy the children pointers as
    // well
    if (!child->leaf) {
        for (int i = 0; i <= sibling->n; ++i) {
            child->children[i + child->n + 1]
                = sibling->children[i];
        }
    }

    // Move all keys after idx in the current node one step
    // before, so as to fill the gap created by moving
    // keys[idx] to child
    for (int i = idx + 1; i < node->n; ++i) {
        node->keys[i - 1] = node->keys[i];
    }

    // Move the child pointers after (idx + 1) in the
    // current node one step before
    for (int i = idx + 2; i <= node->n; ++i) {
        node->children[i - 1] = node->children[i];
    }

    // Update the key count of child and current node
    child->n += sibling->n + 1;
    node->n--;

    // Free the memory occupied by sibling
    free(sibling);
}

int main()
{
    BTree* btree = createBTree(MIN_DEGREE);

    // Insert elements into the B+ tree
    insert(btree, 2);
    insert(btree, 4);
    insert(btree, 7);
    insert(btree, 10);
    insert(btree, 17);
    insert(btree, 21);
    insert(btree, 28);

    // Print the B+ tree
    printf("B+ Tree after insertion: ");
    display(btree->root);
    printf("\n");

    // Search for a key
    int key_to_search = 17;
    bool found = search(btree->root, key_to_search);

    if (found) {
        printf("Key %d found in the B+ tree.\n",
               key_to_search);
    }
    else {
        printf("Key %d not found in the B+ tree.\n",
               key_to_search);
    }

    // Delete element from the B+ tree
    deleteKey(btree, 17);

    // Print the B+ tree after deletion
    printf("B+ Tree after deletion: ");
    display(btree->root);
    printf("\n");

    found = search(btree->root, key_to_search);

    if (found) {
        printf("Key %d found in the B+ tree.\n",
               key_to_search);
    }
    else {
        printf("Key %d not found in the B+ tree.\n",
               key_to_search);
    }

    return 0;
}

        pub fn delete(self: *Self, key: T) !void {
            const value = try self.del(self.root, key);
            switch (value) {
                .SearchFailure => {
                    print("Key {} is not available\n", .{key});
                    return error.KeyNotFound;
                },
                .LessKeys => {
                    // Root has become empty, shrink tree height
                    const uproot = self.root;
                    if (uproot) |ur| {
                        if (ur.n == 0) {
                            self.root = ur.children[0];
                            self.allocator.destroy(ur);
                        }
                    }
                },
                else => {},
            }
        }

        fn del(self: *Self, ptr: ?*Node, key: T) !KeyStatus {
            if (ptr == null) return .SearchFailure;

            const node = ptr.?;
            const n = node.n;
            const pos = searchPos(key, node.keys[0..n]);
            const min = (Order - 1) / 2;

            // =====================================
            // CASE 1: LEAF NODE
            // =====================================
            if (node.leaf) {
                if (pos >= n or node.keys[pos] != key) {
                    return .SearchFailure;
                }

                // Remove key
                for (pos + 1..n) |i| {
                    node.keys[i - 1] = node.keys[i];
                }

                node.n -= 1;

                // Root leaf
                if (node == self.root.?) {
                    return if (node.n > 0) .Success else .LessKeys;
                }

                // Normal leaf
                if (node.n >= min) return .Success;

                return .LessKeys;
            }

            // =====================================
            // CASE 2: INTERNAL NODE
            // =====================================

            // In B+ Tree: If key == keys[pos], go RIGHT
            const child_idx: usize =
                if (pos < n and node.keys[pos] == key)
                    pos + 1
                else
                    pos;

            const status = try self.del(node.children[child_idx], key);

            // =====================================
            // ALWAYS update separator after delete
            // =====================================
            if (child_idx > 0) {
                const child = node.children[child_idx].?;

                if (child.n > 0) {
                    node.keys[child_idx - 1] = child.keys[0];
                }
            }

            // If child still OK → done
            if (status != .LessKeys) {
                return .Success;
            }

            // =====================================
            // UNDERFLOW HANDLING
            // =====================================

            // Try borrow from left
            if (child_idx > 0 and node.children[child_idx - 1].?.n > min) {
                if (node.children[child_idx].?.leaf) {
                    self.borrowFromLeftLeaf(node, child_idx);
                } else {
                    self.borrowFromLeftInternal(node, child_idx);
                }

                return .Success;
            }

            // Try borrow from right
            if (child_idx < n and node.children[child_idx + 1].?.n > min) {
                if (node.children[child_idx].?.leaf) {
                    self.borrowFromRightLeaf(node, child_idx);
                } else {
                    self.borrowFromRightInternal(node, child_idx);
                }

                return .Success;
            }

            // =====================================
            // MERGE
            // =====================================

            const pivot: usize =
                if (child_idx < n) child_idx else child_idx - 1;

            if (node.children[pivot].?.leaf) {
                _ = try self.mergeNodesLeaf(node, pivot);
            } else {
                _ = try self.mergeNodesInternal(node, pivot);
            }

            // =====================================
            // Check parent underflow
            // =====================================

            if (node == self.root.?) {
                return if (node.n > 0) .Success else .LessKeys;
            }

            if (node.n >= min) return .Success;

            return .LessKeys;
        }

        // Borrow Left for LEAF
        fn borrowFromLeftLeaf(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos - 1].?;

            // Shift child right
            var i: isize = @intCast(child.n);
            while (i > 0) : (i -= 1) {
                child.keys[@intCast(i)] = child.keys[@intCast(i - 1)];
            }

            // Move sibling's last key to child's first
            child.keys[0] = sibling.keys[sibling.n - 1];
            child.n += 1;
            sibling.n -= 1;

            // UPDATE PARENT KEY
            // Parent key at pos-1 separates these two. It must become the new min of child.
            parent.keys[pos - 1] = child.keys[0];
        }

        // Borrow Right for LEAF
        fn borrowFromRightLeaf(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos + 1].?;

            // Move sibling's first key to child's last
            child.keys[child.n] = sibling.keys[0];
            child.n += 1;

            // Shift sibling left
            for (0..sibling.n - 1) |i| {
                sibling.keys[i] = sibling.keys[i + 1];
            }
            sibling.n -= 1;

            // UPDATE PARENT KEY
            // Parent key at pos separates child and sibling. It must become the new min of sibling.
            parent.keys[pos] = sibling.keys[0];
        }

        // Merge for LEAF
        fn mergeNodesLeaf(self: *Self, parent: *Node, pos: usize) !KeyStatus {
            const left = parent.children[pos].?;
            const right = parent.children[pos + 1].?;
            const old_n = left.n;

            // B+ Tree Merge Logic:
            // Simply copy all keys from right to left.
            // The separator key in the parent is redundant (it's just a copy of right.keys[0]),
            // so we do NOT pull it down.

            for (0..right.n) |i| {
                left.keys[old_n + i] = right.keys[i];
            }

            // Update links
            left.n = old_n + right.n;
            left.next = right.next;

            // Free right node
            self.allocator.destroy(right);

            // Remove separator from parent
            // Since we discarded the separator key (it was a duplicate of right.keys[0]),
            // we just remove the entry from the parent.

            for (pos + 1..parent.n) |i| {
                parent.keys[i - 1] = parent.keys[i];
                parent.children[i] = parent.children[i + 1];
            }
            parent.children[parent.n] = null;
            parent.n -= 1;

            return .Success;
        }

        // Helper to handle underflow at internal node
        fn borrowFromLeftInternal(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos - 1].?;

            // Shift child right
            var i: isize = @intCast(child.n);
            while (i >= 0) : (i -= 1) {
                child.children[@intCast(i + 1)] = child.children[@intCast(i)];
                if (i > 0) child.keys[@intCast(i)] = child.keys[@intCast(i - 1)];
            }

            // Bring down parent key
            child.keys[0] = parent.keys[pos - 1];

            // Move up sibling's max key
            parent.keys[pos - 1] = sibling.keys[sibling.n - 1];

            // Move sibling's last child
            child.children[0] = sibling.children[sibling.n];

            child.n += 1;
            sibling.n -= 1;
        }

        fn borrowFromRightInternal(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos + 1].?;

            // Bring down parent key to child's end
            child.keys[child.n] = parent.keys[pos];

            // Move up sibling's min key
            parent.keys[pos] = sibling.keys[0];

            // Move sibling's first child to child's end
            child.children[child.n + 1] = sibling.children[0];

            // Shift sibling left
            for (0..sibling.n - 1) |i| {
                sibling.keys[i] = sibling.keys[i + 1];
            }
            for (0..sibling.n) |i| {
                sibling.children[i] = sibling.children[i + 1];
            }

            child.n += 1;
            sibling.n -= 1;
        }

        fn mergeNodesInternal(self: *Self, parent: *Node, pos: usize) !KeyStatus {
            const left = parent.children[pos].?;
            const right = parent.children[pos + 1].?;

            // Pull down parent key
            left.keys[left.n] = parent.keys[pos];

            // Copy right keys/children
            for (0..right.n) |i| {
                left.keys[left.n + 1 + i] = right.keys[i];
                left.children[left.n + 1 + i] = right.children[i];
            }
            left.children[left.n + 1 + right.n] = right.children[right.n];

            left.n += 1 + right.n;

            self.allocator.destroy(right);

            // Remove key from parent
            for (pos + 1..parent.n) |i| {
                parent.keys[i - 1] = parent.keys[i];
                parent.children[i] = parent.children[i + 1];
            }
            parent.children[parent.n] = null;
            parent.n -= 1;

            return .Success;
        }
