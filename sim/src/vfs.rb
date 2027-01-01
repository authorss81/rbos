module SimVfs
    constant MAX_FDS to 16
    constant FD_NONE to -1
    constant O_READ to 0
    constant O_WRITE to 1
    constant O_RDWR to 2
    constant O_APPEND to 3
    constant TMPFS_DEFAULT_MAX_BYTES to 1048576
    constant TMPFS_DEFAULT_MAX_INODES to 256
    constant TMPFS_MAX_BYTES_LIMIT to 1073741824
    constant TMPFS_MAX_INODES_LIMIT to 1024
    constant TMPFS_MAX_IO_BYTES to 65536
    constant TMPFS_VALIDATE_MAX_BLOCKS to 263168
    constant TMPFS_VALIDATE_MAX_DEPTH to 128
    constant TMPFS_VALIDATE_MAX_RADIX to 525312
    constant TMPFS_VALIDATE_MAX_EXTENT_BYTES to 8388608
    constant MAX_COPY_FS to 128
    constant MAX_PATH to 256
    constant MAX_NAME to 64
    constant MAX_DEPTH to 32
    constant MAX_BYTES to 9007199254740991
    constant MAX_FILE_BYTES to 1073741824
    constant MAX_MATERIALIZE_BYTES to 1048576
    constant MAX_COPY_DEPTH to 8
    constant MAX_FILE_EXTENTS to 256
    constant MAX_BLOCK_SPLIT_BYTES to 2097152
    constant MAX_PATH_SCAN_CHARS to 1024
    constant TARFS_MAX_BLOB_BYTES to MAX_MATERIALIZE_BYTES
    constant TARFS_MAX_IMPORT_LINES to 4096

    // BEGIN GENERATED UNICODE POLICY
    constant UNICODE_REJECT_RANGES to [
        0, 31, 127, 159, 173, 173, 768, 879, 884, 884, 888, 889, 894, 894, 896, 899, 903, 903, 907, 907, 909, 909, 930, 930, 1155, 1161, 1328, 1328, 1367, 1368, 1419, 1420,
        1424, 1469, 1471, 1471, 1473, 1474, 1476, 1477, 1479, 1487, 1515, 1518, 1525, 1541, 1552, 1562, 1564, 1564, 1611, 1631, 1648, 1648, 1750, 1757, 1759, 1764, 1767, 1768, 1770, 1773, 1806, 1807,
        1809, 1809, 1840, 1868, 1958, 1968, 1970, 1983, 2027, 2035, 2043, 2045, 2070, 2073, 2075, 2083, 2085, 2087, 2089, 2095, 2111, 2111, 2137, 2141, 2143, 2143, 2155, 2159, 2191, 2207, 2250, 2307,
        2362, 2364, 2366, 2383, 2385, 2399, 2402, 2403, 2433, 2436, 2445, 2446, 2449, 2450, 2473, 2473, 2481, 2481, 2483, 2485, 2490, 2492, 2494, 2509, 2511, 2527, 2530, 2533, 2558, 2564, 2571, 2574,
        2577, 2578, 2601, 2601, 2609, 2609, 2611, 2612, 2614, 2615, 2618, 2651, 2653, 2661, 2672, 2673, 2677, 2677, 2679, 2692, 2702, 2702, 2706, 2706, 2729, 2729, 2737, 2737, 2740, 2740, 2746, 2748,
        2750, 2767, 2769, 2783, 2786, 2789, 2802, 2808, 2810, 2820, 2829, 2830, 2833, 2834, 2857, 2857, 2865, 2865, 2868, 2868, 2874, 2876, 2878, 2910, 2914, 2917, 2936, 2946, 2948, 2948, 2955, 2957,
        2961, 2961, 2966, 2968, 2971, 2971, 2973, 2973, 2976, 2978, 2981, 2983, 2987, 2989, 3002, 3023, 3025, 3045, 3067, 3076, 3085, 3085, 3089, 3089, 3113, 3113, 3130, 3132, 3134, 3159, 3163, 3164,
        3166, 3167, 3170, 3173, 3184, 3190, 3201, 3203, 3213, 3213, 3217, 3217, 3241, 3241, 3252, 3252, 3258, 3260, 3262, 3292, 3295, 3295, 3298, 3301, 3312, 3312, 3315, 3331, 3341, 3341, 3345, 3345,
        3387, 3388, 3390, 3405, 3408, 3411, 3415, 3415, 3426, 3429, 3456, 3460, 3479, 3481, 3506, 3506, 3516, 3516, 3518, 3519, 3527, 3557, 3568, 3571, 3573, 3584, 3633, 3633, 3636, 3646, 3655, 3662,
        3676, 3712, 3715, 3715, 3717, 3717, 3723, 3723, 3748, 3748, 3750, 3750, 3761, 3761, 3764, 3772, 3774, 3775, 3781, 3781, 3783, 3791, 3802, 3803, 3808, 3839, 3864, 3865, 3893, 3893, 3895, 3895,
        3897, 3897, 3902, 3903, 3907, 3907, 3912, 3912, 3917, 3917, 3922, 3922, 3927, 3927, 3932, 3932, 3945, 3945, 3949, 3972, 3974, 3975, 3981, 4029, 4038, 4038, 4045, 4045, 4059, 4095, 4139, 4158,
        4182, 4185, 4190, 4192, 4194, 4196, 4199, 4205, 4209, 4212, 4226, 4237, 4239, 4239, 4250, 4253, 4294, 4294, 4296, 4300, 4302, 4303, 4352, 4607, 4681, 4681, 4686, 4687, 4695, 4695, 4697, 4697,
        4702, 4703, 4745, 4745, 4750, 4751, 4785, 4785, 4790, 4791, 4799, 4799, 4801, 4801, 4806, 4807, 4823, 4823, 4881, 4881, 4886, 4887, 4955, 4959, 4989, 4991, 5018, 5023, 5110, 5111, 5118, 5119,
        5789, 5791, 5881, 5887, 5906, 5918, 5938, 5940, 5943, 5951, 5970, 5983, 5997, 5997, 6001, 6015, 6068, 6099, 6109, 6111, 6122, 6127, 6138, 6143, 6155, 6159, 6170, 6175, 6265, 6271, 6277, 6278,
        6313, 6313, 6315, 6319, 6390, 6399, 6431, 6463, 6465, 6467, 6510, 6511, 6517, 6527, 6572, 6575, 6602, 6607, 6619, 6621, 6679, 6685, 6741, 6783, 6794, 6799, 6810, 6815, 6830, 6916, 6964, 6980,
        6989, 6989, 7019, 7027, 7040, 7042, 7073, 7085, 7142, 7163, 7204, 7226, 7242, 7244, 7307, 7311, 7355, 7356, 7368, 7378, 7380, 7400, 7405, 7405, 7412, 7412, 7415, 7417, 7419, 7423, 7616, 7679,
        7958, 7959, 7966, 7967, 8006, 8007, 8014, 8015, 8024, 8024, 8026, 8026, 8028, 8028, 8030, 8030, 8049, 8049, 8051, 8051, 8053, 8053, 8055, 8055, 8057, 8057, 8059, 8059, 8061, 8063, 8117, 8117,
        8123, 8123, 8126, 8126, 8133, 8133, 8137, 8137, 8139, 8139, 8147, 8149, 8155, 8156, 8163, 8163, 8171, 8171, 8174, 8177, 8181, 8181, 8185, 8185, 8187, 8187, 8189, 8189, 8191, 8193, 8203, 8207,
        8232, 8238, 8288, 8303, 8306, 8307, 8335, 8335, 8349, 8351, 8385, 8447, 8486, 8486, 8490, 8491, 8588, 8591, 9001, 9002, 9258, 9279, 9291, 9311, 10972, 10972, 11124, 11125, 11158, 11158, 11503, 11505,
        11508, 11512, 11558, 11558, 11560, 11564, 11566, 11567, 11624, 11630, 11633, 11647, 11671, 11679, 11687, 11687, 11695, 11695, 11703, 11703, 11711, 11711, 11719, 11719, 11727, 11727, 11735, 11735, 11743, 11775, 11870, 11903,
        11930, 11930, 12020, 12031, 12246, 12271, 12330, 12335, 12352, 12352, 12439, 12442, 12544, 12548, 12592, 12592, 12687, 12687, 12774, 12782, 12831, 12831, 42125, 42127, 42183, 42191, 42540, 42559, 42607, 42610, 42612, 42621,
        42654, 42655, 42736, 42737, 42744, 42751, 42958, 42959, 42962, 42962, 42964, 42964, 42973, 42993, 43010, 43010, 43014, 43014, 43019, 43019, 43043, 43047, 43052, 43055, 43066, 43071, 43128, 43137, 43188, 43213, 43226, 43249,
        43263, 43263, 43302, 43309, 43335, 43358, 43360, 43395, 43443, 43456, 43470, 43470, 43482, 43485, 43493, 43493, 43519, 43519, 43561, 43583, 43587, 43587, 43596, 43599, 43610, 43611, 43643, 43645, 43696, 43696, 43698, 43700,
        43703, 43704, 43710, 43711, 43713, 43713, 43715, 43738, 43755, 43759, 43765, 43776, 43783, 43784, 43791, 43792, 43799, 43807, 43815, 43815, 43823, 43823, 43884, 43887, 44003, 44010, 44012, 44015, 44026, 44031, 55204, 64013,
        64016, 64016, 64018, 64018, 64021, 64030, 64032, 64032, 64034, 64034, 64037, 64038, 64042, 64255, 64263, 64274, 64280, 64287, 64298, 64334, 64451, 64466, 64912, 64913, 64968, 64974, 64976, 65007, 65024, 65039, 65050, 65071,
        65107, 65107, 65127, 65127, 65132, 65135, 65141, 65141, 65277, 65280, 65471, 65473, 65480, 65481, 65488, 65489, 65496, 65497, 65501, 65503, 65511, 65511, 65519, 65531, 65534, 65535, 65548, 65548, 65575, 65575, 65595, 65595,
        65598, 65598, 65614, 65615, 65630, 65663, 65787, 65791, 65795, 65798, 65844, 65846, 65935, 65935, 65949, 65951, 65953, 65999, 66045, 66175, 66205, 66207, 66257, 66272, 66300, 66303, 66340, 66348, 66379, 66383, 66422, 66431,
        66462, 66462, 66500, 66503, 66518, 66559, 66718, 66719, 66730, 66735, 66772, 66775, 66812, 66815, 66856, 66863, 66916, 66926, 66939, 66939, 66955, 66955, 66963, 66963, 66966, 66966, 66978, 66978, 66994, 66994, 67002, 67002,
        67005, 67007, 67060, 67071, 67383, 67391, 67414, 67423, 67432, 67455, 67462, 67462, 67505, 67505, 67515, 67583, 67590, 67591, 67593, 67593, 67638, 67638, 67641, 67643, 67645, 67646, 67670, 67670, 67743, 67750, 67760, 67807,
        67827, 67827, 67830, 67834, 67868, 67870, 67898, 67902, 67904, 67967, 68024, 68027, 68048, 68049, 68097, 68111, 68116, 68116, 68120, 68120, 68150, 68159, 68169, 68175, 68185, 68191, 68256, 68287, 68325, 68330, 68343, 68351,
        68406, 68408, 68438, 68439, 68467, 68471, 68498, 68504, 68509, 68520, 68528, 68607, 68681, 68735, 68787, 68799, 68851, 68857, 68900, 68911, 68922, 68927, 68966, 68973, 68998, 69005, 69008, 69215, 69247, 69247, 69290, 69292,
        69294, 69295, 69298, 69313, 69317, 69375, 69416, 69423, 69446, 69456, 69466, 69487, 69506, 69509, 69514, 69551, 69580, 69599, 69623, 69634, 69688, 69702, 69710, 69713, 69744, 69744, 69747, 69748, 69750, 69762, 69808, 69818,
        69821, 69821, 69826, 69839, 69865, 69871, 69882, 69890, 69927, 69941, 69957, 69958, 69960, 69967, 70003, 70003, 70007, 70018, 70067, 70080, 70089, 70092, 70094, 70095, 70112, 70112, 70133, 70143, 70162, 70162, 70188, 70199,
        70206, 70206, 70209, 70271, 70279, 70279, 70281, 70281, 70286, 70286, 70302, 70302, 70314, 70319, 70367, 70383, 70394, 70404, 70413, 70414, 70417, 70418, 70441, 70441, 70449, 70449, 70452, 70452, 70458, 70460, 70462, 70479,
        70481, 70492, 70498, 70527, 70538, 70538, 70540, 70541, 70543, 70543, 70582, 70582, 70584, 70608, 70610, 70610, 70614, 70614, 70617, 70655, 70709, 70726, 70748, 70748, 70750, 70750, 70754, 70783, 70832, 70851, 70856, 70863,
        70874, 71039, 71087, 71104, 71132, 71167, 71216, 71232, 71237, 71247, 71258, 71263, 71277, 71295, 71339, 71351, 71354, 71359, 71370, 71375, 71396, 71423, 71451, 71471, 71495, 71679, 71724, 71738, 71740, 71839, 71923, 71934,
        71943, 71944, 71946, 71947, 71956, 71956, 71959, 71959, 71984, 71998, 72000, 72000, 72002, 72003, 72007, 72015, 72026, 72095, 72104, 72105, 72145, 72160, 72164, 72191, 72193, 72202, 72243, 72249, 72251, 72254, 72263, 72271,
        72273, 72283, 72330, 72345, 72355, 72367, 72441, 72447, 72458, 72639, 72674, 72687, 72698, 72703, 72713, 72713, 72751, 72767, 72774, 72783, 72813, 72815, 72848, 72959, 72967, 72967, 72970, 72970, 73009, 73029, 73031, 73039,
        73050, 73055, 73062, 73062, 73065, 73065, 73098, 73111, 73113, 73119, 73130, 73439, 73459, 73462, 73465, 73473, 73475, 73475, 73489, 73489, 73524, 73538, 73562, 73647, 73649, 73663, 73714, 73726, 74650, 74751, 74863, 74863,
        74869, 74879, 75076, 77711, 77811, 77823, 78896, 78912, 78919, 78943, 82939, 82943, 83527, 90367, 90398, 90415, 90426, 92159, 92729, 92735, 92767, 92767, 92778, 92781, 92863, 92863, 92874, 92879, 92910, 92916, 92918, 92927,
        92976, 92982, 92998, 93007, 93018, 93018, 93026, 93026, 93048, 93052, 93072, 93503, 93562, 93759, 93851, 93951, 94027, 94031, 94033, 94098, 94112, 94175, 94180, 94207, 100344, 100351, 101590, 101630, 101641, 110575, 110580, 110580,
        110588, 110588, 110591, 110591, 110883, 110897, 110899, 110927, 110931, 110932, 110934, 110947, 110952, 110959, 111356, 113663, 113771, 113775, 113789, 113791, 113801, 113807, 113818, 113819, 113821, 113822, 113824, 117759, 118010, 118015, 118452, 118607,
        118724, 118783, 119030, 119039, 119079, 119080, 119134, 119145, 119149, 119170, 119173, 119179, 119210, 119213, 119227, 119232, 119275, 119295, 119362, 119364, 119366, 119487, 119508, 119519, 119540, 119551, 119639, 119647, 119673, 119807, 119893, 119893,
        119965, 119965, 119968, 119969, 119971, 119972, 119975, 119976, 119981, 119981, 119994, 119994, 119996, 119996, 120004, 120004, 120070, 120070, 120075, 120076, 120085, 120085, 120093, 120093, 120122, 120122, 120127, 120127, 120133, 120133, 120135, 120137,
        120145, 120145, 120486, 120487, 120780, 120781, 121344, 121398, 121403, 121452, 121461, 121461, 121476, 121476, 121484, 122623, 122655, 122660, 122667, 122927, 122990, 123135, 123181, 123190, 123198, 123199, 123210, 123213, 123216, 123535, 123566, 123583,
        123628, 123631, 123642, 123646, 123648, 124111, 124140, 124143, 124154, 124367, 124398, 124399, 124411, 124414, 124416, 124895, 124903, 124903, 124908, 124908, 124911, 124911, 124927, 124927, 125125, 125126, 125136, 125183, 125252, 125258, 125260, 125263,
        125274, 125277, 125280, 126064, 126133, 126208, 126270, 126463, 126468, 126468, 126496, 126496, 126499, 126499, 126501, 126502, 126504, 126504, 126515, 126515, 126520, 126520, 126522, 126522, 126524, 126529, 126531, 126534, 126536, 126536, 126538, 126538,
        126540, 126540, 126544, 126544, 126547, 126547, 126549, 126550, 126552, 126552, 126554, 126554, 126556, 126556, 126558, 126558, 126560, 126560, 126563, 126563, 126565, 126566, 126571, 126571, 126579, 126579, 126584, 126584, 126589, 126589, 126591, 126591,
        126602, 126602, 126620, 126624, 126628, 126628, 126634, 126634, 126652, 126703, 126706, 126975, 127020, 127023, 127124, 127135, 127151, 127152, 127168, 127168, 127184, 127184, 127222, 127231, 127406, 127461, 127491, 127503, 127548, 127551, 127561, 127567,
        127570, 127583, 127590, 127743, 128728, 128731, 128749, 128751, 128765, 128767, 128887, 128890, 128986, 128991, 129004, 129007, 129009, 129023, 129036, 129039, 129096, 129103, 129114, 129119, 129160, 129167, 129198, 129199, 129212, 129215, 129218, 129279,
        129620, 129631, 129646, 129647, 129661, 129663, 129674, 129678, 129735, 129741, 129757, 129758, 129770, 129775, 129785, 129791, 129939, 129939, 130042, 131071, 173792, 173823, 177978, 177983, 178206, 178207, 183970, 183983, 191457, 191471, 192094, 196607,
        201547, 201551, 205744, 1114111,
    ]
        // END GENERATED UNICODE POLICY


    to list_set(v001_items, v001_index, v001_value)
        set v001_out to []
        set v001_i to 0
        for each v001_item in v001_items
            if v001_i is v001_index then
                set v001_out to push(v001_out, v001_value)
            else
                set v001_out to push(v001_out, v001_item)
            end
            set v001_i to v001_i + 1
        end
        give back v001_out
    end

    to is_finite_number(v002f_value)
        if is_number(v002f_value) is no then
            give back no
        end
        // Reject non-finite numbers before any relational comparison:
        // NaN fails self-inequality, and +/-Infinity fails x - x.
        if v002f_value is not v002f_value then
            give back no
        end
        if v002f_value - v002f_value is not 0 then
            give back no
        end
        give back yes
    end

    to is_whole_number(v002_value)
        if is_number(v002_value) is no then
            give back no
        end
        if v002_value is not v002_value then
            give back no
        end
        if v002_value - v002_value is not 0 then
            give back no
        end
        if v002_value < 0 - MAX_BYTES or v002_value > MAX_BYTES then
            give back no
        end
        if floor(v002_value) is not v002_value then
            give back no
        end
        give back yes
    end

    to valid_integer(v003_value, v003_lo, v003_hi)
        if is_whole_number(v003_value) is no then
            give back no
        end
        if v003_value < v003_lo or v003_value > v003_hi then
            give back no
        end
        give back yes
    end

    to clamp_nonneg(v004_n)
        if is_whole_number(v004_n) is no then
            give back 0
        end
        if v004_n < 0 then
            give back 0
        end
        give back v004_n
    end

    to utf8_byte_len_capped(v005c_s, v005c_cap)
        if is_text(v005c_s) is no or is_whole_number(v005c_cap) is no then
            give back 0 - 1
        end
        if v005c_cap < 0 then
            give back 0 - 1
        end
        set v005c_chars to length(v005c_s)
        if v005c_chars is 0 then
            give back 0
        end
        if v005c_chars > v005c_cap then
            give back v005c_cap + 1
        end
        set v005c_total to 0
        set v005c_i to 0
        set v005c_chunk to 16384
        while v005c_i < v005c_chars
            set v005c_n to v005c_chars - v005c_i
            if v005c_n > v005c_chunk then
                set v005c_n to v005c_chunk
            end
            set v005c_part to text.slice(v005c_s, v005c_i, v005c_n)
            if is_text(v005c_part) is no or length(v005c_part) is not v005c_n then
                give back 0 - 1
            end
            set v005c_bytes to bytes_from_text(v005c_part)
            set v005c_total to v005c_total + length(v005c_bytes)
            if v005c_total > v005c_cap then
                give back v005c_cap + 1
            end
            set v005c_i to v005c_i + v005c_n
        end
        give back v005c_total
    end

    to byte_len(v005_s)
        if is_text(v005_s) is no then
            give back 0 - 1
        end
        if length(v005_s) is 0 then
            give back 0
        end
        give back utf8_byte_len_capped(v005_s, MAX_BYTES)
    end

    to str_len(v006_s)
        set v006_n to byte_len(v006_s)
        if v006_n < 0 then
            give back 0
        end
        give back v006_n
    end

    to path_cont_byte(v013b_value)
        if is_whole_number(v013b_value) is no then
            give back no
        end
        if v013b_value >= 128 and v013b_value <= 191 then
            give back yes
        end
        give back no
    end

    to utf8_bytes_valid_any(uv008_bytes)
        if is_list(uv008_bytes) is no then
            give back no
        end
        set uv008_total to length(uv008_bytes)
        set uv008_i to 0
        while uv008_i < uv008_total
            set uv008_b to uv008_bytes[uv008_i]
            if is_number(uv008_b) is no then
                give back no
            end
            if uv008_b is not uv008_b then
                give back no
            end
            if uv008_b - uv008_b is not 0 then
                give back no
            end
            if uv008_b < 0 or uv008_b > 255 then
                give back no
            end
            if floor(uv008_b) is not uv008_b then
                give back no
            end
            if uv008_b < 128 then
                set uv008_i to uv008_i + 1
            else if uv008_b >= 194 and uv008_b <= 223 then
                if uv008_i + 1 >= uv008_total then
                    give back no
                end
                set uv008_c to uv008_bytes[uv008_i + 1]
                if is_number(uv008_c) is no then
                    give back no
                end
                if uv008_c is not uv008_c then
                    give back no
                end
                if uv008_c - uv008_c is not 0 then
                    give back no
                end
                if uv008_c < 128 or uv008_c > 191 then
                    give back no
                end
                if floor(uv008_c) is not uv008_c then
                    give back no
                end
                set uv008_i to uv008_i + 2
            else if uv008_b is 224 then
                if uv008_i + 2 >= uv008_total then
                    give back no
                end
                set uv008_c to uv008_bytes[uv008_i + 1]
                set uv008_d to uv008_bytes[uv008_i + 2]
                if is_number(uv008_c) is no or is_number(uv008_d) is no then
                    give back no
                end
                if uv008_c is not uv008_c or uv008_d is not uv008_d then
                    give back no
                end
                if uv008_c - uv008_c is not 0 or uv008_d - uv008_d is not 0 then
                    give back no
                end
                if uv008_c < 160 or uv008_c > 191 or uv008_d < 128 or uv008_d > 191 then
                    give back no
                end
                if floor(uv008_c) is not uv008_c or floor(uv008_d) is not uv008_d then
                    give back no
                end
                set uv008_i to uv008_i + 3
            else if uv008_b >= 225 and uv008_b <= 236 or uv008_b >= 238 and uv008_b <= 239 then
                if uv008_i + 2 >= uv008_total then
                    give back no
                end
                set uv008_c to uv008_bytes[uv008_i + 1]
                set uv008_d to uv008_bytes[uv008_i + 2]
                if is_number(uv008_c) is no or is_number(uv008_d) is no then
                    give back no
                end
                if uv008_c is not uv008_c or uv008_d is not uv008_d then
                    give back no
                end
                if uv008_c - uv008_c is not 0 or uv008_d - uv008_d is not 0 then
                    give back no
                end
                if uv008_c < 128 or uv008_c > 191 or uv008_d < 128 or uv008_d > 191 then
                    give back no
                end
                if floor(uv008_c) is not uv008_c or floor(uv008_d) is not uv008_d then
                    give back no
                end
                set uv008_i to uv008_i + 3
            else if uv008_b is 237 then
                if uv008_i + 2 >= uv008_total then
                    give back no
                end
                set uv008_c to uv008_bytes[uv008_i + 1]
                set uv008_d to uv008_bytes[uv008_i + 2]
                if is_number(uv008_c) is no or is_number(uv008_d) is no then
                    give back no
                end
                if uv008_c is not uv008_c or uv008_d is not uv008_d then
                    give back no
                end
                if uv008_c - uv008_c is not 0 or uv008_d - uv008_d is not 0 then
                    give back no
                end
                if uv008_c < 128 or uv008_c > 159 or uv008_d < 128 or uv008_d > 191 then
                    give back no
                end
                if floor(uv008_c) is not uv008_c or floor(uv008_d) is not uv008_d then
                    give back no
                end
                set uv008_i to uv008_i + 3
            else if uv008_b is 240 then
                if uv008_i + 3 >= uv008_total then
                    give back no
                end
                set uv008_c to uv008_bytes[uv008_i + 1]
                set uv008_d to uv008_bytes[uv008_i + 2]
                set uv008_e to uv008_bytes[uv008_i + 3]
                if is_number(uv008_c) is no or is_number(uv008_d) is no or is_number(uv008_e) is no then
                    give back no
                end
                if uv008_c is not uv008_c or uv008_d is not uv008_d or uv008_e is not uv008_e then
                    give back no
                end
                if uv008_c - uv008_c is not 0 or uv008_d - uv008_d is not 0 or uv008_e - uv008_e is not 0 then
                    give back no
                end
                if uv008_c < 144 or uv008_c > 191 or uv008_d < 128 or uv008_d > 191 or uv008_e < 128 or uv008_e > 191 then
                    give back no
                end
                if floor(uv008_c) is not uv008_c or floor(uv008_d) is not uv008_d or floor(uv008_e) is not uv008_e then
                    give back no
                end
                set uv008_i to uv008_i + 4
            else if uv008_b >= 241 and uv008_b <= 243 then
                if uv008_i + 3 >= uv008_total then
                    give back no
                end
                set uv008_c to uv008_bytes[uv008_i + 1]
                set uv008_d to uv008_bytes[uv008_i + 2]
                set uv008_e to uv008_bytes[uv008_i + 3]
                if is_number(uv008_c) is no or is_number(uv008_d) is no or is_number(uv008_e) is no then
                    give back no
                end
                if uv008_c is not uv008_c or uv008_d is not uv008_d or uv008_e is not uv008_e then
                    give back no
                end
                if uv008_c - uv008_c is not 0 or uv008_d - uv008_d is not 0 or uv008_e - uv008_e is not 0 then
                    give back no
                end
                if uv008_c < 128 or uv008_c > 191 or uv008_d < 128 or uv008_d > 191 or uv008_e < 128 or uv008_e > 191 then
                    give back no
                end
                if floor(uv008_c) is not uv008_c or floor(uv008_d) is not uv008_d or floor(uv008_e) is not uv008_e then
                    give back no
                end
                set uv008_i to uv008_i + 4
            else if uv008_b is 244 then
                if uv008_i + 3 >= uv008_total then
                    give back no
                end
                set uv008_c to uv008_bytes[uv008_i + 1]
                set uv008_d to uv008_bytes[uv008_i + 2]
                set uv008_e to uv008_bytes[uv008_i + 3]
                if is_number(uv008_c) is no or is_number(uv008_d) is no or is_number(uv008_e) is no then
                    give back no
                end
                if uv008_c is not uv008_c or uv008_d is not uv008_d or uv008_e is not uv008_e then
                    give back no
                end
                if uv008_c - uv008_c is not 0 or uv008_d - uv008_d is not 0 or uv008_e - uv008_e is not 0 then
                    give back no
                end
                if uv008_c < 128 or uv008_c > 143 or uv008_d < 128 or uv008_d > 191 or uv008_e < 128 or uv008_e > 191 then
                    give back no
                end
                if floor(uv008_c) is not uv008_c or floor(uv008_d) is not uv008_d or floor(uv008_e) is not uv008_e then
                    give back no
                end
                set uv008_i to uv008_i + 4
            else
                give back no
            end
        end
        give back yes
    end

    to utf8_bytes_valid_any_chunked(u8c_bytes)
        if is_list(u8c_bytes) is no then
            give back no
        end
        set u8c_total to length(u8c_bytes)
        set u8c_pos to 0
        while u8c_pos < u8c_total
            set u8c_n to 65536
            if u8c_pos + u8c_n >= u8c_total then
                set u8c_n to u8c_total - u8c_pos
            else
                set u8c_end to u8c_pos + u8c_n
                set u8c_extra to 0
                while u8c_end < u8c_total and u8c_extra < 3 and path_cont_byte(u8c_bytes[u8c_end]) is yes
                    set u8c_end to u8c_end + 1
                    set u8c_extra to u8c_extra + 1
                end
                set u8c_n to u8c_end - u8c_pos
            end
            set u8c_chunk to take(skip(u8c_bytes, u8c_pos), u8c_n)
            if length(u8c_chunk) is not u8c_n or utf8_bytes_valid_any(u8c_chunk) is no then
                give back no
            end
            set u8c_pos to u8c_pos + u8c_n
        end
        give back yes
    end

    to str_slice_checked(v007_s, v007_start, v007_count)
        if is_text(v007_s) is no then
            give back {ok: no, data: "", reason: "bad_text"}
        end
        if is_whole_number(v007_start) is no or is_whole_number(v007_count) is no then
            give back {ok: no, data: "", reason: "bad_args"}
        end
        if v007_start < 0 or v007_count < 0 then
            give back {ok: no, data: "", reason: "bad_range"}
        end
        if v007_start > MAX_BYTES or v007_count > MAX_BYTES then
            give back {ok: no, data: "", reason: "bad_range"}
        end
        set v007_slen to utf8_byte_len_capped(v007_s, MAX_MATERIALIZE_BYTES)
        if v007_slen < 0 then
            give back {ok: no, data: "", reason: "bad_text"}
        end
        if v007_slen > MAX_MATERIALIZE_BYTES then
            give back {ok: no, data: "", reason: "too_large"}
        end
        set v007_bytes to bytes_from_text(v007_s)
        if length(v007_bytes) > MAX_MATERIALIZE_BYTES then
            give back {ok: no, data: "", reason: "too_large"}
        end
        if utf8_bytes_valid_any(v007_bytes) is no then
            give back {ok: no, data: "", reason: "bad_utf8"}
        end
        set v007_total to length(v007_bytes)
        if v007_start > v007_total then
            give back {ok: no, data: "", reason: "out_of_range"}
        end
        if v007_start < v007_total then
            if path_cont_byte(v007_bytes[v007_start]) is yes then
                give back {ok: no, data: "", reason: "bad_utf8"}
            end
        end
        if v007_count is 0 then
            give back {ok: yes, data: "", reason: "empty"}
        end
        if v007_start >= v007_total then
            give back {ok: no, data: "", reason: "out_of_range"}
        end
        set v007_avail to v007_total - v007_start
        set v007_take_n to v007_count
        if v007_take_n > v007_avail then
            set v007_take_n to v007_avail
        end
        if v007_take_n > MAX_MATERIALIZE_BYTES then
            give back {ok: no, data: "", reason: "too_large"}
        end
        if v007_take_n <= 0 then
            give back {ok: yes, data: "", reason: "empty"}
        end
        if path_cont_byte(v007_bytes[v007_start]) is yes then
            give back {ok: no, data: "", reason: "bad_utf8"}
        end
        set v007_end to v007_start + v007_take_n
        if v007_end < v007_total then
            if path_cont_byte(v007_bytes[v007_end]) is yes then
                give back {ok: no, data: "", reason: "bad_utf8"}
            end
        end
        set v007_out to []
        set v007_i to 0
        while v007_i < v007_take_n
            set v007_out to push(v007_out, v007_bytes[v007_start + v007_i])
            set v007_i to v007_i + 1
        end
        give back {ok: yes, data: bytes_text(v007_out), reason: "ok"}
    end

    // Legacy string-returning wrapper retained for compatibility. Callers that
    // must distinguish malformed input from an empty/out-of-range slice use
    // str_slice_checked and propagate its ok/reason fields.
    to str_slice(v007_s, v007_start, v007_count)
        set v007_res to str_slice_checked(v007_s, v007_start, v007_count)
        if v007_res.ok is yes then
            give back v007_res.data
        end
        give back ""
    end

    to byte_slice_checked(v008_bytes, v008_start, v008_count)
        if is_list(v008_bytes) is no then
            give back {ok: no, data: [], reason: "bad_bytes"}
        end
        if is_whole_number(v008_start) is no or is_whole_number(v008_count) is no then
            give back {ok: no, data: [], reason: "bad_args"}
        end
        if v008_start < 0 or v008_count < 0 or v008_start > MAX_BYTES or v008_count > MAX_BYTES then
            give back {ok: no, data: [], reason: "bad_range"}
        end
        if v008_count > MAX_MATERIALIZE_BYTES then
            give back {ok: no, data: [], reason: "too_large"}
        end
        set v008_total to length(v008_bytes)
        set v008_check_i to 0
        while v008_check_i < v008_total
            set v008_check_b to v008_bytes[v008_check_i]
            if is_number(v008_check_b) is no then
                give back {ok: no, data: [], reason: "bad_byte"}
            end
            if v008_check_b is not v008_check_b then
                give back {ok: no, data: [], reason: "bad_byte"}
            end
            if v008_check_b - v008_check_b is not 0 then
                give back {ok: no, data: [], reason: "bad_byte"}
            end
            if v008_check_b < 0 or v008_check_b > 255 then
                give back {ok: no, data: [], reason: "bad_byte"}
            end
            if floor(v008_check_b) is not v008_check_b then
                give back {ok: no, data: [], reason: "bad_byte"}
            end
            set v008_check_i to v008_check_i + 1
        end
        if v008_start > v008_total then
            give back {ok: no, data: [], reason: "out_of_range"}
        end
        if v008_count is 0 then
            give back {ok: yes, data: [], reason: "empty"}
        end
        if v008_start >= v008_total then
            give back {ok: no, data: [], reason: "out_of_range"}
        end
        set v008_take_n to v008_count
        if v008_take_n > v008_total - v008_start then
            set v008_take_n to v008_total - v008_start
        end
        set v008_out to []
        set v008_i to 0
        while v008_i < v008_take_n
            set v008_out to push(v008_out, v008_bytes[v008_start + v008_i])
            set v008_i to v008_i + 1
        end
        give back {ok: yes, data: v008_out, reason: "ok"}
    end

    to byte_slice(v008_bytes, v008_start, v008_count)
        set v008_res to byte_slice_checked(v008_bytes, v008_start, v008_count)
        if v008_res.ok is yes then
            give back v008_res.data
        end
        give back []
    end

    to byte_slice_chunked_checked(v008c_bytes, v008c_start, v008c_count)
        if is_list(v008c_bytes) is no then
            give back {ok: no, data: [], reason: "bad_bytes"}
        end
        if is_whole_number(v008c_start) is no or is_whole_number(v008c_count) is no then
            give back {ok: no, data: [], reason: "bad_args"}
        end
        if v008c_start < 0 or v008c_count < 0 or v008c_start > MAX_BYTES or v008c_count > MAX_BYTES then
            give back {ok: no, data: [], reason: "bad_range"}
        end
        if v008c_count > MAX_BLOCK_SPLIT_BYTES then
            give back {ok: no, data: [], reason: "too_large"}
        end
        set v008c_total to length(v008c_bytes)
        if v008c_total > MAX_BLOCK_SPLIT_BYTES then
            give back {ok: no, data: [], reason: "too_large"}
        end
        if v008c_count is 0 then
            if v008c_start > v008c_total then
                give back {ok: no, data: [], reason: "out_of_range"}
            end
            set v008c_check_pos to 0
            while v008c_check_pos < v008c_total
                set v008c_check_end to v008c_check_pos + 65536
                if v008c_check_end > v008c_total then
                    set v008c_check_end to v008c_total
                end
                set v008c_check_i to v008c_check_pos
                while v008c_check_i < v008c_check_end
                    set v008c_check_b to v008c_bytes[v008c_check_i]
                    if is_number(v008c_check_b) is no then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    if v008c_check_b is not v008c_check_b then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    if v008c_check_b - v008c_check_b is not 0 then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    if v008c_check_b < 0 or v008c_check_b > 255 then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    if floor(v008c_check_b) is not v008c_check_b then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    set v008c_check_i to v008c_check_i + 1
                end
                set v008c_check_pos to v008c_check_end
            end
            give back {ok: yes, data: [], reason: "empty"}
        end
        if v008c_start >= v008c_total or v008c_start + v008c_count > v008c_total then
            give back {ok: no, data: [], reason: "out_of_range"}
        end
        set v008c_out to []
        set v008c_done to 0
        while v008c_done < v008c_count
            set v008c_chunk_n to MAX_MATERIALIZE_BYTES
            if v008c_chunk_n > v008c_count - v008c_done then
                set v008c_chunk_n to v008c_count - v008c_done
            end
            set v008c_chunk to take(skip(v008c_bytes, v008c_start + v008c_done), v008c_chunk_n)
            if length(v008c_chunk) is not v008c_chunk_n then
                give back {ok: no, data: [], reason: "bad_bytes"}
            end
            set v008c_sub_pos to 0
            while v008c_sub_pos < v008c_chunk_n
                set v008c_sub_n to 65536
                if v008c_sub_n > v008c_chunk_n - v008c_sub_pos then
                    set v008c_sub_n to v008c_chunk_n - v008c_sub_pos
                end
                set v008c_ci to 0
                while v008c_ci < v008c_sub_n
                    set v008c_cb to v008c_chunk[v008c_sub_pos + v008c_ci]
                    if is_number(v008c_cb) is no then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    if v008c_cb is not v008c_cb then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    if v008c_cb - v008c_cb is not 0 then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    if v008c_cb < 0 or v008c_cb > 255 then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    if floor(v008c_cb) is not v008c_cb then
                        give back {ok: no, data: [], reason: "bad_byte"}
                    end
                    set v008c_ci to v008c_ci + 1
                end
                set v008c_sub_pos to v008c_sub_pos + v008c_sub_n
            end
            set v008c_out to chain(v008c_out, v008c_chunk)
            set v008c_done to v008c_done + v008c_chunk_n
        end
        give back {ok: yes, data: v008c_out, reason: "ok"}
    end

    to byte_slice_chunked(v008c_bytes, v008c_start, v008c_count)
        set v008c_res to byte_slice_chunked_checked(v008c_bytes, v008c_start, v008c_count)
        if v008c_res.ok is yes then
            give back v008c_res.data
        end
        give back []
    end

    to zero_bytes(v009_count)
        if is_whole_number(v009_count) is no then
            give back []
        end
        if v009_count < 0 or v009_count > MAX_MATERIALIZE_BYTES then
            give back []
        end
        set v009_out to []
        set v009_i to 0
        while v009_i < v009_count
            set v009_out to push(v009_out, 0)
            set v009_i to v009_i + 1
        end
        give back v009_out
    end

    to bytes_splice(v010_base, v010_start, v010_mid)
        if is_list(v010_base) is no or is_list(v010_mid) is no then
            give back []
        end
        if is_whole_number(v010_start) is no then
            give back []
        end
        if v010_start < 0 or v010_start > MAX_MATERIALIZE_BYTES then
            give back []
        end
        set v010_total to length(v010_base)
        set v010_mid_len to length(v010_mid)
        if v010_total > MAX_MATERIALIZE_BYTES or v010_mid_len > MAX_MATERIALIZE_BYTES then
            give back []
        end
        if v010_start + v010_mid_len > MAX_MATERIALIZE_BYTES then
            give back []
        end
        set v010_out_len to v010_total
        if v010_start > v010_total then
            set v010_out_len to v010_start + v010_mid_len
        else if v010_start + v010_mid_len > v010_out_len then
            set v010_out_len to v010_start + v010_mid_len
        end
        if v010_out_len > MAX_MATERIALIZE_BYTES then
            give back []
        end
        set v010_guard to 0
        while v010_guard < v010_total
            set v010_b to v010_base[v010_guard]
            if is_number(v010_b) is no then
                give back []
            end
            if v010_b is not v010_b then
                give back []
            end
            if v010_b - v010_b is not 0 then
                give back []
            end
            if v010_b < 0 or v010_b > 255 then
                give back []
            end
            if floor(v010_b) is not v010_b then
                give back []
            end
            set v010_guard to v010_guard + 1
        end
        while v010_guard < v010_total + v010_mid_len
            set v010_m to v010_mid[v010_guard - v010_total]
            if is_number(v010_m) is no then
                give back []
            end
            if v010_m is not v010_m then
                give back []
            end
            if v010_m - v010_m is not 0 then
                give back []
            end
            if v010_m < 0 or v010_m > 255 then
                give back []
            end
            if floor(v010_m) is not v010_m then
                give back []
            end
            set v010_guard to v010_guard + 1
        end
        set v010_out to []
        if v010_start > v010_total then
            set v010_out to chain(v010_out, v010_base)
            set v010_gap to zero_bytes(v010_start - v010_total)
            if length(v010_gap) is not v010_start - v010_total then
                give back []
            end
            set v010_out to chain(v010_out, v010_gap)
        else
            set v010_out to chain(v010_out, take(v010_base, v010_start))
        end
        set v010_out to chain(v010_out, v010_mid)
        set v010_suffix_start to v010_start + v010_mid_len
        if v010_suffix_start < v010_total then
            set v010_out to chain(v010_out, skip(v010_base, v010_suffix_start))
        end
        give back v010_out
    end

    to starts_with(v011_s, v011_prefix)
        if is_text(v011_s) is no or is_text(v011_prefix) is no then
            give back no
        end
        set v011_slen to utf8_byte_len_capped(v011_s, MAX_MATERIALIZE_BYTES)
        set v011_plen_cap to utf8_byte_len_capped(v011_prefix, MAX_MATERIALIZE_BYTES)
        if v011_slen < 0 or v011_slen > MAX_MATERIALIZE_BYTES or v011_plen_cap < 0 or v011_plen_cap > MAX_MATERIALIZE_BYTES then
            give back no
        end
        set v011_sbytes to bytes_from_text(v011_s)
        set v011_pbytes to bytes_from_text(v011_prefix)
        set v011_slen to length(v011_sbytes)
        set v011_plen to length(v011_pbytes)
        if v011_plen > v011_slen then
            give back no
        end
        set v011_i to 0
        while v011_i < v011_plen
            if v011_sbytes[v011_i] is not v011_pbytes[v011_i] then
                give back no
            end
            set v011_i to v011_i + 1
        end
        give back yes
    end

    to path_is_abs(v012_path)
        if is_text(v012_path) is no then
            give back no
        end
        give back starts_with(v012_path, "/")
    end

    to path_bytes_has_control(v013_bytes)
        set v013_i to 0
        while v013_i < length(v013_bytes)
            set v013_b to v013_bytes[v013_i]
            if is_whole_number(v013_b) is no then
                give back yes
            end
            if v013_b < 32 or v013_b is 127 then
                give back yes
            end
            set v013_i to v013_i + 1
        end
        give back no
    end

    to unicode_control_rejected(uccp)
        if is_whole_number(uccp) is no then
            give back yes
        end
        if uccp < 0 or uccp > 1114111 then
            give back yes
        end
        if uccp < 32 or (uccp >= 127 and uccp <= 159) or uccp is 173 then
            give back yes
        end
        if uccp < 768 then
            give back no
        end
        set ucc_lo to 0
        set ucc_hi to floor(length(UNICODE_REJECT_RANGES) / 2) - 1
        while ucc_lo <= ucc_hi
            set ucc_mid to floor((ucc_lo + ucc_hi) / 2)
            set ucc_idx to ucc_mid * 2
            set ucc_first to UNICODE_REJECT_RANGES[ucc_idx]
            set ucc_last to UNICODE_REJECT_RANGES[ucc_idx + 1]
            if uccp < ucc_first then
                set ucc_hi to ucc_mid - 1
            else if uccp > ucc_last then
                set ucc_lo to ucc_mid + 1
            else
                give back yes
            end
        end
        give back no
    end

    to path_codepoint_allowed(pca_cp)
        if unicode_control_rejected(pca_cp) is yes then
            give back no
        end
        give back yes
    end
    to path_bytes_valid(v013c_bytes)
        if is_list(v013c_bytes) is no then
            give back no
        end
        set v013c_total to length(v013c_bytes)
        set v013c_i to 0
        while v013c_i < v013c_total
            set v013c_pre to v013c_bytes[v013c_i]
            if is_number(v013c_pre) is no then
                give back no
            end
            if v013c_pre is not v013c_pre then
                give back no
            end
            if v013c_pre - v013c_pre is not 0 then
                give back no
            end
            if v013c_pre < 0 or v013c_pre > 255 then
                give back no
            end
            if floor(v013c_pre) is not v013c_pre then
                give back no
            end
            set v013c_i to v013c_i + 1
        end
        set v013c_i to 0
        while v013c_i < v013c_total
            set v013c_b to v013c_bytes[v013c_i]
            if v013c_b < 32 or v013c_b is 127 then
                give back no
            end
            if v013c_b < 128 then
                set v013c_i to v013c_i + 1
            else if v013c_b >= 194 and v013c_b <= 223 then
                if v013c_i + 1 >= v013c_total then
                    give back no
                end
                if v013c_bytes[v013c_i + 1] < 128 or v013c_bytes[v013c_i + 1] > 191 then
                    give back no
                end
                set v013c_cp to (v013c_b - 192) * 64 + (v013c_bytes[v013c_i + 1] - 128)
                if path_codepoint_allowed(v013c_cp) is no then
                    give back no
                end
                set v013c_i to v013c_i + 2
            else if v013c_b is 224 then
                if v013c_i + 2 >= v013c_total then
                    give back no
                end
                if v013c_bytes[v013c_i + 1] < 160 or v013c_bytes[v013c_i + 1] > 191 or v013c_bytes[v013c_i + 2] < 128 or v013c_bytes[v013c_i + 2] > 191 then
                    give back no
                end
                set v013c_cp to (v013c_b - 224) * 4096 + (v013c_bytes[v013c_i + 1] - 128) * 64 + (v013c_bytes[v013c_i + 2] - 128)
                if path_codepoint_allowed(v013c_cp) is no then
                    give back no
                end
                set v013c_i to v013c_i + 3
            else if (v013c_b >= 225 and v013c_b <= 236) or (v013c_b >= 238 and v013c_b <= 239) then
                if v013c_i + 2 >= v013c_total then
                    give back no
                end
                if v013c_bytes[v013c_i + 1] < 128 or v013c_bytes[v013c_i + 1] > 191 or v013c_bytes[v013c_i + 2] < 128 or v013c_bytes[v013c_i + 2] > 191 then
                    give back no
                end
                set v013c_cp to (v013c_b - 224) * 4096 + (v013c_bytes[v013c_i + 1] - 128) * 64 + (v013c_bytes[v013c_i + 2] - 128)
                if path_codepoint_allowed(v013c_cp) is no then
                    give back no
                end
                set v013c_i to v013c_i + 3
            else if v013c_b is 237 then
                if v013c_i + 2 >= v013c_total then
                    give back no
                end
                if v013c_bytes[v013c_i + 1] < 128 or v013c_bytes[v013c_i + 1] > 159 or v013c_bytes[v013c_i + 2] < 128 or v013c_bytes[v013c_i + 2] > 191 then
                    give back no
                end
                set v013c_cp to (v013c_b - 224) * 4096 + (v013c_bytes[v013c_i + 1] - 128) * 64 + (v013c_bytes[v013c_i + 2] - 128)
                if path_codepoint_allowed(v013c_cp) is no then
                    give back no
                end
                set v013c_i to v013c_i + 3
            else if v013c_b is 240 then
                if v013c_i + 3 >= v013c_total then
                    give back no
                end
                if v013c_bytes[v013c_i + 1] < 144 or v013c_bytes[v013c_i + 1] > 191 or v013c_bytes[v013c_i + 2] < 128 or v013c_bytes[v013c_i + 2] > 191 or v013c_bytes[v013c_i + 3] < 128 or v013c_bytes[v013c_i + 3] > 191 then
                    give back no
                end
                set v013c_cp to (v013c_b - 240) * 262144 + (v013c_bytes[v013c_i + 1] - 128) * 4096 + (v013c_bytes[v013c_i + 2] - 128) * 64 + (v013c_bytes[v013c_i + 3] - 128)
                if path_codepoint_allowed(v013c_cp) is no then
                    give back no
                end
                set v013c_i to v013c_i + 4
            else if v013c_b >= 241 and v013c_b <= 243 then
                if v013c_i + 3 >= v013c_total then
                    give back no
                end
                if v013c_bytes[v013c_i + 1] < 128 or v013c_bytes[v013c_i + 1] > 191 or v013c_bytes[v013c_i + 2] < 128 or v013c_bytes[v013c_i + 2] > 191 or v013c_bytes[v013c_i + 3] < 128 or v013c_bytes[v013c_i + 3] > 191 then
                    give back no
                end
                set v013c_cp to (v013c_b - 240) * 262144 + (v013c_bytes[v013c_i + 1] - 128) * 4096 + (v013c_bytes[v013c_i + 2] - 128) * 64 + (v013c_bytes[v013c_i + 3] - 128)
                if path_codepoint_allowed(v013c_cp) is no then
                    give back no
                end
                set v013c_i to v013c_i + 4
            else if v013c_b is 244 then
                if v013c_i + 3 >= v013c_total then
                    give back no
                end
                if v013c_bytes[v013c_i + 1] < 128 or v013c_bytes[v013c_i + 1] > 143 or v013c_bytes[v013c_i + 2] < 128 or v013c_bytes[v013c_i + 2] > 191 or v013c_bytes[v013c_i + 3] < 128 or v013c_bytes[v013c_i + 3] > 191 then
                    give back no
                end
                set v013c_cp to (v013c_b - 240) * 262144 + (v013c_bytes[v013c_i + 1] - 128) * 4096 + (v013c_bytes[v013c_i + 2] - 128) * 64 + (v013c_bytes[v013c_i + 3] - 128)
                if path_codepoint_allowed(v013c_cp) is no then
                    give back no
                end
                set v013c_i to v013c_i + 4
            else
                give back no
            end
        end
        give back yes
    end

    to path_prepare(v014_raw)
        if is_text(v014_raw) is no then
            give back {ok: no, path: "", reason: "bad_path"}
        end
        if length(v014_raw) is 0 then
            give back {ok: no, path: "", reason: "bad_path"}
        end
        set v014_raw_cap to utf8_byte_len_capped(v014_raw, MAX_PATH - 1)
        if v014_raw_cap < 0 then
            give back {ok: no, path: "", reason: "bad_path"}
        end
        if v014_raw_cap >= MAX_PATH then
            give back {ok: no, path: "", reason: "path_too_long"}
        end
        set v014_raw_bytes to bytes_from_text(v014_raw)
        set v014_raw_len to length(v014_raw_bytes)
        if v014_raw_len <= 0 then
            give back {ok: no, path: "", reason: "bad_path"}
        end
        if v014_raw_len >= MAX_PATH then
            give back {ok: no, path: "", reason: "path_too_long"}
        end
        if path_bytes_valid(v014_raw_bytes) is no then
            give back {ok: no, path: "", reason: "bad_path"}
        end
        set v014_work to v014_raw
        if path_is_abs(v014_work) is no then
            set v014_work to "/" + v014_work
        end
        set v014_parts to split(v014_work, "/")
        set v014_stack to []
        for each v014_part in v014_parts
            if v014_part is not "" then
                if v014_part is not "." then
                    if v014_part is ".." then
                        if length(v014_stack) is 0 then
                            give back {ok: no, path: "", reason: "bad_path"}
                        end
                        set v014_stack to take(v014_stack, length(v014_stack) - 1)
                    else
                        if byte_len(v014_part) >= MAX_NAME then
                            give back {ok: no, path: "", reason: "path_too_long"}
                        end
                        set v014_stack to push(v014_stack, v014_part)
                    end
                end
            end
        end
        if length(v014_stack) > MAX_DEPTH then
            give back {ok: no, path: "", reason: "path_too_long"}
        end
        set v014_out to "/"
        if length(v014_stack) > 0 then
            set v014_out to "/" + join(v014_stack, "/")
        end
        if byte_len(v014_out) >= MAX_PATH then
            give back {ok: no, path: "", reason: "path_too_long"}
        end
        give back {ok: yes, path: v014_out, reason: "ok"}
    end

    to normalize_path(v015_path)
        if is_text(v015_path) is no then
            give back ""
        end
        set v015_prep to path_prepare(v015_path)
        if v015_prep.ok is no then
            give back ""
        end
        give back v015_prep.path
    end

    to path_has_dotdot_segment(ph016b_name)
        if is_text(ph016b_name) is no then
            give back yes
        end
        set ph016b_parts to split(ph016b_name, "/")
        for each ph016b_part in ph016b_parts
            if ph016b_part is ".." then
                give back yes
            end
        end
        give back no
    end

    to fs_path_prepare_live(fpl_fs, fpl_raw)
        set fpl_prep to path_prepare(fpl_raw)
        if fpl_prep.ok is no then
            give back fpl_prep
        end
        if path_has_dotdot_segment(fpl_raw) is no then
            give back fpl_prep
        end
        set fpl_work to fpl_raw
        if path_is_abs(fpl_work) is no then
            set fpl_work to "/" + fpl_work
        end
        set fpl_stack to []
        for each fpl_part in split(fpl_work, "/")
            if fpl_part is not "" and fpl_part is not "." then
                if fpl_part is ".." then
                    if length(fpl_stack) is 0 then
                        give back {ok: no, path: "", reason: "bad_path"}
                    end
                    set fpl_prefix to "/" + join(fpl_stack, "/")
                    set fpl_cur_lk to walk_lookup(fpl_fs, fpl_prefix)
                    if fpl_cur_lk.ok is no then
                        give back {ok: no, path: "", reason: fpl_cur_lk.reason}
                    end
                    if fpl_cur_lk.inode.kind is not "dir" then
                        give back {ok: no, path: "", reason: "not_dir"}
                    end
                    if inode_executable_by(fpl_cur_lk.inode, fs_caller_id(fpl_fs)) is no then
                        give back {ok: no, path: "", reason: "not_searchable"}
                    end
                    set fpl_stack to take(fpl_stack, length(fpl_stack) - 1)
                else
                    if byte_len(fpl_part) >= MAX_NAME then
                        give back {ok: no, path: "", reason: "path_too_long"}
                    end
                    if length(fpl_stack) >= MAX_DEPTH then
                        give back {ok: no, path: "", reason: "path_too_long"}
                    end
                    set fpl_stack to push(fpl_stack, fpl_part)
                end
            end
        end
        set fpl_out to "/"
        if length(fpl_stack) > 0 then
            set fpl_out to "/" + join(fpl_stack, "/")
        end
        if byte_len(fpl_out) >= MAX_PATH then
            give back {ok: no, path: "", reason: "path_too_long"}
        end
        give back {ok: yes, path: fpl_out, reason: "ok"}
    end

    to vfs_lookup_norm_raw(vln_vfs, vln_path)
        if fs_valid_fast(vln_vfs) is no then
            give back {ok: no, inode: nothing, reason: "bad_fs", path: vln_path}
        end
        if is_text(vln_path) is no then
            give back {ok: no, inode: nothing, reason: "bad_path", path: vln_path}
        end
        set vln_input_pp to path_prepare(vln_path)
        if vln_input_pp.ok is no or vln_input_pp.path is not vln_path then
            give back {ok: no, inode: nothing, reason: "bad_path", path: vln_path}
        end
        if path_has_dotdot_segment(vln_path) is yes then
            give back {ok: no, inode: nothing, reason: "bad_path", path: vln_path}
        end
        set vln_cur_fs to vln_vfs
        set vln_cur_path to vln_path
        set vln_depth to 0
        while vln_depth <= 8
            if is_record(vln_cur_fs) is no then
                give back {ok: no, inode: nothing, reason: "bad_fs", path: vln_path}
            end
            set vln_best to mount_find_longest(vln_cur_fs, vln_cur_path)
            if vln_best is nothing then
                set vln_lk to walk_lookup(vln_cur_fs, vln_cur_path)
                if vln_lk.ok is no then
                    give back {ok: no, inode: nothing, reason: vln_lk.reason, path: vln_path}
                end
                give back {ok: yes, inode: vln_lk.inode, reason: "ok", path: vln_path}
            end
            if mount_path_valid(vln_best.path) is no or is_record(vln_best.fs) is no then
                give back {ok: no, inode: nothing, reason: "bad_fs", path: vln_path}
            end
            set vln_bound_lk to lookup_access_allowed(walk_lookup(vln_cur_fs, vln_best.path), fs_caller_id(vln_cur_fs))
            if vln_bound_lk.ok is no then
                give back {ok: no, inode: nothing, reason: vln_bound_lk.reason, path: vln_path}
            end
            set vln_rel to "/"
            if vln_cur_path is not vln_best.path then
                if starts_with(vln_cur_path, vln_best.path + "/") is no then
                    give back {ok: no, inode: nothing, reason: "bad_fs", path: vln_path}
                end
                set vln_rest_res to str_slice_checked(vln_cur_path, str_len(vln_best.path), str_len(vln_cur_path) - str_len(vln_best.path))
                if vln_rest_res.ok is no then
                    give back {ok: no, inode: nothing, reason: "bad_path", path: vln_path}
                end
                set vln_rel_prep to path_prepare(vln_rest_res.data)
                if vln_rel_prep.ok is no or path_has_dotdot_segment(vln_rest_res.data) is yes then
                    give back {ok: no, inode: nothing, reason: "bad_path", path: vln_path}
                end
                set vln_rel to vln_rel_prep.path
            end
            set vln_cur_fs to vln_best.fs
            set vln_cur_path to vln_rel
            set vln_depth to vln_depth + 1
        end
        give back {ok: no, inode: nothing, reason: "bad_fs", path: vln_path}
    end

    to mount_path_valid(mpv_path)
        if is_text(mpv_path) is no then
            give back no
        end
        set mpv_pp to path_prepare(mpv_path)
        if mpv_pp.ok is no or mpv_pp.path is not mpv_path or mpv_path is "/" then
            give back no
        end
        set mpv_len to utf8_byte_len_capped(mpv_path, MAX_PATH - 1)
        if mpv_len <= 0 or mpv_len >= MAX_PATH then
            give back no
        end
        give back yes
    end

    to vfs_mount_boundary(vmb_vfs, vmb_prefix)
        if is_record(vmb_vfs) is no or is_text(vmb_prefix) is no then
            give back {ok: no, matched: no, exhausted: no}
        end
        set vmb_prefix_pp to path_prepare(vmb_prefix)
        if vmb_prefix_pp.ok is no or vmb_prefix_pp.path is not vmb_prefix then
            give back {ok: no, matched: no, exhausted: no}
        end
        if path_has_dotdot_segment(vmb_prefix) is yes then
            give back {ok: no, matched: no, exhausted: no}
        end
        if fs_valid(vmb_vfs) is no then
            give back {ok: no, matched: no, exhausted: no}
        end
        set vmb_cur to vmb_vfs
        set vmb_rem to vmb_prefix
        set vmb_depth to 0
        while vmb_depth <= 8
            if is_record(vmb_cur) is no or is_list(vmb_cur.mounts) is no then
                give back {ok: no, matched: no, exhausted: no}
            end
            if length(vmb_cur.mounts) > 64 then
                give back {ok: no, matched: no, exhausted: no}
            end
            set vmb_seen_paths to []
            set vmb_best to nothing
            set vmb_best_len to -1
            for each vmb_m in vmb_cur.mounts
                if is_record(vmb_m) is no then
                    give back {ok: no, matched: no, exhausted: no}
                end
                if is_record(vmb_m.fs) is no then
                    give back {ok: no, matched: no, exhausted: no}
                end
                if mount_path_valid(vmb_m.path) is no then
                    give back {ok: no, matched: no, exhausted: no}
                end
                if contains(vmb_seen_paths, vmb_m.path) is yes then
                    give back {ok: no, matched: no, exhausted: no}
                end
                for each vmb_prev_path in vmb_seen_paths
                    if starts_with(vmb_m.path, vmb_prev_path + "/") is yes or starts_with(vmb_prev_path, vmb_m.path + "/") is yes then
                        give back {ok: no, matched: no, exhausted: no}
                    end
                end
                set vmb_seen_paths to push(vmb_seen_paths, vmb_m.path)
                set vmb_match to no
                if vmb_rem is vmb_m.path then
                    set vmb_match to yes
                else if starts_with(vmb_rem, vmb_m.path + "/") is yes then
                    set vmb_match to yes
                end
                if vmb_match is yes then
                    set vmb_mlen to str_len(vmb_m.path)
                    if vmb_mlen > vmb_best_len then
                        set vmb_best to vmb_m
                        set vmb_best_len to vmb_mlen
                    end
                end
            end
            if vmb_best is nothing then
                give back {ok: yes, matched: no, exhausted: no}
            end
            if is_record(vmb_best.fs) is no then
                give back {ok: no, matched: no, exhausted: no}
            end
            if vmb_rem is vmb_best.path then
                give back {ok: yes, matched: yes, exhausted: no}
            end
            if starts_with(vmb_rem, vmb_best.path + "/") is no then
                give back {ok: no, matched: no, exhausted: no}
            end
            set vmb_suffix_res to str_slice_checked(vmb_rem, str_len(vmb_best.path), str_len(vmb_rem) - str_len(vmb_best.path))
            if vmb_suffix_res.ok is no then
                give back {ok: no, matched: no, exhausted: no}
            end
            set vmb_suffix to vmb_suffix_res.data
            if vmb_suffix is "" or path_is_abs(vmb_suffix) is no then
                give back {ok: no, matched: no, exhausted: no}
            end
            set vmb_cur to vmb_best.fs
            set vmb_rem to vmb_suffix
            set vmb_depth to vmb_depth + 1
        end
        give back {ok: yes, matched: no, exhausted: yes}
    end

    to vfs_path_prepare(vpp_vfs, vpp_raw)
        set vpp_prep to path_prepare(vpp_raw)
        if vpp_prep.ok is no then
            give back vpp_prep
        end
        if path_has_dotdot_segment(vpp_raw) is no then
            give back vpp_prep
        end
        set vpp_work to vpp_raw
        if path_is_abs(vpp_work) is no then
            set vpp_work to "/" + vpp_work
        end
        set vpp_stack to []
        for each vpp_part in split(vpp_work, "/")
            if vpp_part is not "" and vpp_part is not "." then
                if vpp_part is ".." then
                    if length(vpp_stack) <= 0 then
                        give back {ok: no, path: "", reason: "bad_path"}
                    end
                    set vpp_prefix to "/" + join(vpp_stack, "/")
                    if length(vpp_stack) is 1 then
                        set vpp_prefix to "/" + vpp_stack[0]
                    end
                    set vpp_boundary to vfs_mount_boundary(vpp_vfs, vpp_prefix)
                    if vpp_boundary.ok is no or vpp_boundary.matched is yes or vpp_boundary.exhausted is yes then
                        give back {ok: no, path: "", reason: "bad_path"}
                    end
                    set vpp_cur_lk to vfs_lookup_norm_raw(vpp_vfs, vpp_prefix)
                    if vpp_cur_lk.ok is no then
                        give back {ok: no, path: "", reason: vpp_cur_lk.reason}
                    end
                    if vpp_cur_lk.inode.kind is not "dir" then
                        give back {ok: no, path: "", reason: "not_dir"}
                    end
                    if inode_executable_by(vpp_cur_lk.inode, fs_caller_id(vpp_vfs)) is no then
                        give back {ok: no, path: "", reason: "not_searchable"}
                    end
                    set vpp_stack to take(vpp_stack, length(vpp_stack) - 1)
                else
                    if byte_len(vpp_part) >= MAX_NAME then
                        give back {ok: no, path: "", reason: "path_too_long"}
                    end
                    if length(vpp_stack) >= MAX_DEPTH then
                        give back {ok: no, path: "", reason: "path_too_long"}
                    end
                    set vpp_stack to push(vpp_stack, vpp_part)
                end
            end
        end
        set vpp_out to "/"
        if length(vpp_stack) > 0 then
            set vpp_out to "/" + join(vpp_stack, "/")
        end
        if byte_len(vpp_out) >= MAX_PATH then
            give back {ok: no, path: "", reason: "path_too_long"}
        end
        give back {ok: yes, path: vpp_out, reason: "ok"}
    end

    to path_join(v016_base, v016_name)
        if is_text(v016_base) is no or is_text(v016_name) is no then
            give back ""
        end
        set v016_base_cap to utf8_byte_len_capped(v016_base, MAX_PATH_SCAN_CHARS)
        set v016_name_cap to utf8_byte_len_capped(v016_name, MAX_PATH_SCAN_CHARS)
        if v016_base_cap <= 0 or v016_name_cap <= 0 then
            give back ""
        end
        if v016_base_cap > MAX_PATH_SCAN_CHARS or v016_name_cap > MAX_PATH_SCAN_CHARS then
            give back ""
        end
        if path_is_abs(v016_name) is yes then
            give back ""
        end
        if v016_name is "." or v016_name is ".." then
            give back ""
        end
        if starts_with(v016_name, "/") is yes then
            give back ""
        end
        set v016_parts to split(v016_name, "/")
        if length(v016_parts) is not 1 then
            give back ""
        end
        if v016_parts[0] is not v016_name then
            give back ""
        end
        if path_has_dotdot_segment(v016_name) is yes then
            give back ""
        end
        if path_bytes_valid(bytes_from_text(v016_name)) is no then
            give back ""
        end
        set v016_bp to path_prepare(v016_base)
        if v016_bp.ok is no then
            give back ""
        end
        if v016_bp.path is "/" then
            set v016_prep_a to path_prepare("/" + v016_name)
            if v016_prep_a.ok is no then
                give back ""
            end
            give back v016_prep_a.path
        end
        set v016_prep_b to path_prepare(v016_bp.path + "/" + v016_name)
        if v016_prep_b.ok is no then
            give back ""
        end
        if v016_prep_b.path is not v016_bp.path then
            if starts_with(v016_prep_b.path, v016_bp.path + "/") is no then
                give back ""
            end
        end
        give back v016_prep_b.path
    end

    to path_parent(v017_path)
        set v017_prep to path_prepare(v017_path)
        if v017_prep.ok is no then
            give back ""
        end
        set v017_norm to v017_prep.path
        if v017_norm is "/" then
            give back "/"
        end
        set v017_stack to []
        set v017_parts to split(v017_norm, "/")
        for each v017_part in v017_parts
            if v017_part is not "" then
                set v017_stack to push(v017_stack, v017_part)
            end
        end
        if length(v017_stack) <= 1 then
            give back "/"
        end
        set v017_out to "/" + join(take(v017_stack, length(v017_stack) - 1), "/")
        give back v017_out
    end

    to path_basename(v018_path)
        set v018_prep to path_prepare(v018_path)
        if v018_prep.ok is no then
            give back ""
        end
        set v018_norm to v018_prep.path
        if v018_norm is "/" then
            give back "/"
        end
        set v018_parts to split(v018_norm, "/")
        set v018_last to ""
        for each v018_part in v018_parts
            if v018_part is not "" then
                set v018_last to v018_part
            end
        end
        give back v018_last
    end

    to path_parts(v019_path)
        set v019_prep to path_prepare(v019_path)
        if v019_prep.ok is no then
            give back []
        end
        set v019_out to []
        set v019_parts to split(v019_prep.path, "/")
        for each v019_part in v019_parts
            if v019_part is not "" then
                set v019_out to push(v019_out, v019_part)
            end
        end
        give back v019_out
    end

    to new_inode(v020_id, v020_kind, v020_name, v020_mode)
        give back {
            id: v020_id,
            kind: v020_kind,
            name: v020_name,
            mode: v020_mode,
            size: 0,
            data: "",
            blocks: [],
            children: [],
            target: "",
            dev_expose: no,
            owner_id: 0
        }
    end

    to flag_ok(v121_value)
        if v121_value is yes or v121_value is no then
            give back yes
        end
        give back no
    end

    to inode_owner_id(ioi_inode)
        if is_record(ioi_inode) is no then
            give back 0 - 1
        end
        if valid_integer(ioi_inode.owner_id, 0, MAX_BYTES) is no then
            give back 0 - 1
        end
        give back ioi_inode.owner_id
    end

    to fs_caller_id(fci_fs)
        if is_record(fci_fs) is no then
            give back 0 - 1
        end
        if valid_integer(fci_fs.caller_id, 0, MAX_BYTES) is no then
            give back 0 - 1
        end
        give back fci_fs.caller_id
    end

    to inode_effective_mode(iem_inode, iem_caller)
        if is_record(iem_inode) is no then
            give back 0
        end
        if valid_integer(iem_inode.mode, 0, 511) is no then
            give back 0
        end
        set iem_owner to inode_owner_id(iem_inode)
        if iem_owner >= 0 and iem_owner is iem_caller then
            give back iem_inode.mode
        end
        give back (iem_inode.mode mod 8) * 64
    end

    to inode_readable_by(irb_inode, irb_caller)
        give back mode_readable(inode_effective_mode(irb_inode, irb_caller))
    end

    to inode_writable_by(iwb_inode, iwb_caller)
        give back mode_writable(inode_effective_mode(iwb_inode, iwb_caller))
    end

    to inode_executable_by(ieb_inode, ieb_caller)
        give back mode_executable(inode_effective_mode(ieb_inode, ieb_caller))
    end

    to inode_valid_owner(iwo_inode)
        if is_record(iwo_inode) is no then
            give back no
        end
        if valid_integer(iwo_inode.owner_id, 0, MAX_BYTES) is no then
            give back no
        end
        give back yes
    end

    to sorted_has_dup(sh_items)
        if is_list(sh_items) is no then
            give back no
        end
        set sh_i to 1
        while sh_i < length(sh_items)
            if sh_items[sh_i] is sh_items[sh_i - 1] then
                give back yes
            end
            set sh_i to sh_i + 1
        end
        give back no
    end

    to external_refs_clone(erc_refs)
        if is_list(erc_refs) is no then
            give back nothing
        end
        if length(erc_refs) > TMPFS_MAX_INODES_LIMIT then
            give back nothing
        end
        set erc_out to []
        set erc_seen to []
        for each erc_ref in erc_refs
            if is_record(erc_ref) is no then
                give back nothing
            end
            if valid_integer(erc_ref.id, 1, MAX_BYTES) is no then
                give back nothing
            end
            if valid_integer(erc_ref.size, 0, MAX_FILE_BYTES) is no then
                give back nothing
            end
            set erc_seen to push(erc_seen, erc_ref.id)
            set erc_out to push(erc_out, {id: erc_ref.id, size: erc_ref.size})
        end
        set erc_seen to sort(erc_seen)
        if sorted_has_dup(erc_seen) is yes then
            give back nothing
        end
        give back erc_out
    end

    to external_refs_has(erh_refs, erh_id)
        if is_list(erh_refs) is no then
            give back no
        end
        for each erh_ref in erh_refs
            if is_record(erh_ref) is yes and erh_ref.id is erh_id then
                give back yes
            end
        end
        give back no
    end

    to external_refs_update(eru_refs, eru_id, eru_size)
        if external_refs_clone(eru_refs) is nothing then
            give back nothing
        end
        if valid_integer(eru_id, 1, MAX_BYTES) is no then
            give back nothing
        end
        if valid_integer(eru_size, 0, MAX_FILE_BYTES) is no then
            give back nothing
        end
        set eru_out to []
        for each eru_ref in eru_refs
            if eru_ref.id is eru_id then
                set eru_out to push(eru_out, {id: eru_id, size: eru_size})
            else
                set eru_out to push(eru_out, {id: eru_ref.id, size: eru_ref.size})
            end
        end
        give back eru_out
    end

    to external_refs_remove(erx_refs, erx_id)
        if external_refs_clone(erx_refs) is nothing then
            give back nothing
        end
        if valid_integer(erx_id, 1, MAX_BYTES) is no then
            give back nothing
        end
        set erx_out to []
        for each erx_ref in erx_refs
            if erx_ref.id is not erx_id then
                set erx_out to push(erx_out, {id: erx_ref.id, size: erx_ref.size})
            end
        end
        give back erx_out
    end

    to list_insert(v122_items, v122_index, v122_value)
        set v122_out to []
        set v122_i to 0
        set v122_placed to no
        while v122_i < length(v122_items)
            if v122_i is v122_index and v122_placed is no then
                set v122_out to push(v122_out, v122_value)
                set v122_placed to yes
            end
            set v122_out to push(v122_out, v122_items[v122_i])
            set v122_i to v122_i + 1
        end
        if v122_placed is no then
            set v122_out to push(v122_out, v122_value)
        end
        give back v122_out
    end

    to blocks_measure(vbm_blocks, vbm_size, vbm_budget_bytes, vbm_budget_blocks)
        if is_list(vbm_blocks) is no then
            give back {ok: no, bytes: 0, count: 0, lens: []}
        end
        if is_whole_number(vbm_size) is no or is_whole_number(vbm_budget_bytes) is no or is_whole_number(vbm_budget_blocks) is no then
            give back {ok: no, bytes: 0, count: 0, lens: []}
        end
        if vbm_size < 0 or vbm_size > MAX_FILE_BYTES or vbm_budget_bytes < 0 or vbm_budget_blocks < 0 then
            give back {ok: no, bytes: 0, count: 0, lens: []}
        end
        set vbm_n to length(vbm_blocks)
        if vbm_n > MAX_FILE_EXTENTS or vbm_n > vbm_budget_blocks then
            give back {ok: no, bytes: 0, count: 0, lens: []}
        end
        set vbm_prev_end to 0
        set vbm_total to 0
        set vbm_lens to []
        set vbm_i to 0
        while vbm_i < vbm_n
            set vbm_blk to vbm_blocks[vbm_i]
            if is_record(vbm_blk) is no then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if is_whole_number(vbm_blk.start) is no then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if vbm_blk.start < 0 or vbm_blk.start > vbm_size then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if is_text(vbm_blk.data) is no then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            set vbm_len to utf8_byte_len_capped(vbm_blk.data, MAX_BLOCK_SPLIT_BYTES)
            if vbm_len <= 0 or vbm_len > MAX_BLOCK_SPLIT_BYTES then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if vbm_total + vbm_len > vbm_budget_bytes then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if vbm_blk.len is not nothing then
                if is_whole_number(vbm_blk.len) is no or vbm_blk.len is not vbm_len then
                    give back {ok: no, bytes: 0, count: 0, lens: []}
                end
            end
            set vbm_total to vbm_total + vbm_len
            if vbm_total > vbm_budget_bytes or vbm_total > MAX_FILE_BYTES then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            set vbm_end to vbm_blk.start + vbm_len
            if vbm_end > MAX_FILE_BYTES or vbm_end > vbm_size then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if vbm_blk.start < vbm_prev_end then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            set vbm_prev_end to vbm_end
            set vbm_lens to push(vbm_lens, vbm_len)
            set vbm_i to vbm_i + 1
        end
        give back {ok: yes, bytes: vbm_total, count: vbm_n, lens: vbm_lens}
    end

    to blocks_measure_fast(vbmf_blocks, vbmf_size, vbmf_budget_bytes, vbmf_budget_blocks)
        if is_list(vbmf_blocks) is no then
            give back {ok: no, bytes: 0, count: 0, lens: []}
        end
        if is_whole_number(vbmf_size) is no or is_whole_number(vbmf_budget_bytes) is no or is_whole_number(vbmf_budget_blocks) is no then
            give back {ok: no, bytes: 0, count: 0, lens: []}
        end
        if vbmf_size < 0 or vbmf_size > MAX_FILE_BYTES or vbmf_budget_bytes < 0 or vbmf_budget_blocks < 0 then
            give back {ok: no, bytes: 0, count: 0, lens: []}
        end
        set vbmf_n to length(vbmf_blocks)
        if vbmf_n > MAX_FILE_EXTENTS or vbmf_n > vbmf_budget_blocks then
            give back {ok: no, bytes: 0, count: 0, lens: []}
        end
        set vbmf_prev_end to 0
        set vbmf_total to 0
        set vbmf_lens to []
        set vbmf_i to 0
        while vbmf_i < vbmf_n
            set vbmf_blk to vbmf_blocks[vbmf_i]
            if is_record(vbmf_blk) is no or is_whole_number(vbmf_blk.start) is no or is_text(vbmf_blk.data) is no then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if vbmf_blk.start < 0 or vbmf_blk.start > vbmf_size then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            set vbmf_chars to length(vbmf_blk.data)
            if is_whole_number(vbmf_chars) is no then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            set vbmf_len to 0
            if vbmf_blk.len is nothing then
                if vbmf_chars <= 0 or vbmf_chars > MAX_BLOCK_SPLIT_BYTES then
                    give back {ok: no, bytes: 0, count: 0, lens: []}
                end
                set vbmf_len to utf8_byte_len_capped(vbmf_blk.data, MAX_BLOCK_SPLIT_BYTES)
            else
                if is_whole_number(vbmf_blk.len) is no or vbmf_blk.len <= 0 or vbmf_blk.len > MAX_BLOCK_SPLIT_BYTES then
                    give back {ok: no, bytes: 0, count: 0, lens: []}
                end
                if vbmf_blk.len < vbmf_chars or vbmf_blk.len > vbmf_chars * 4 then
                    give back {ok: no, bytes: 0, count: 0, lens: []}
                end
                set vbmf_len to vbmf_blk.len
            end
            if vbmf_len <= 0 or vbmf_len > MAX_BLOCK_SPLIT_BYTES then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if vbmf_total + vbmf_len > vbmf_budget_bytes then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            set vbmf_total to vbmf_total + vbmf_len
            if vbmf_total > vbmf_budget_bytes or vbmf_total > MAX_FILE_BYTES then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            set vbmf_end to vbmf_blk.start + vbmf_len
            if vbmf_end > MAX_FILE_BYTES or vbmf_end > vbmf_size then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            if vbmf_blk.start < vbmf_prev_end then
                give back {ok: no, bytes: 0, count: 0, lens: []}
            end
            set vbmf_prev_end to vbmf_end
            set vbmf_lens to push(vbmf_lens, vbmf_len)
            set vbmf_i to vbmf_i + 1
        end
        give back {ok: yes, bytes: vbmf_total, count: vbmf_n, lens: vbmf_lens}
    end

    to extent_clone(v123_extent)
        if is_record(v123_extent) is no then
            give back nothing
        end
        if is_whole_number(v123_extent.start) is no or is_text(v123_extent.data) is no then
            give back nothing
        end
        if v123_extent.start < 0 or v123_extent.start > MAX_FILE_BYTES then
            give back nothing
        end
        set v123_len to utf8_byte_len_capped(v123_extent.data, MAX_BLOCK_SPLIT_BYTES)
        if v123_len <= 0 or v123_len > MAX_BLOCK_SPLIT_BYTES then
            give back nothing
        end
        if v123_extent.len is not nothing then
            if is_whole_number(v123_extent.len) is no or v123_extent.len is not v123_len then
                give back nothing
            end
        end
        if v123_extent.start + v123_len > MAX_FILE_BYTES then
            give back nothing
        end
        give back {start: v123_extent.start, data: v123_extent.data, len: v123_len}
    end

    to blocks_clone(v124_blocks)
        set v124_meas to blocks_measure(v124_blocks, MAX_FILE_BYTES, TMPFS_VALIDATE_MAX_EXTENT_BYTES, MAX_FILE_EXTENTS)
        if v124_meas.ok is no then
            give back nothing
        end
        set v124_out to []
        set v124_i to 0
        for each v124_ext in v124_blocks
            set v124_len to v124_meas.lens[v124_i]
            set v124_out to push(v124_out, {start: v124_ext.start, data: v124_ext.data, len: v124_len})
            set v124_i to v124_i + 1
        end
        give back v124_out
    end

    to fs_errors_clone(fec_list)
        if is_list(fec_list) is no then
            give back nothing
        end
        if length(fec_list) > TARFS_MAX_IMPORT_LINES then
            give back nothing
        end
        set fec_out to []
        for each fec_entry in fec_list
            if is_record(fec_entry) is no then
                give back nothing
            end
            if valid_integer(fec_entry.line, 0, TARFS_MAX_IMPORT_LINES) is no then
                give back nothing
            end
            if is_text(fec_entry.name) is no or is_text(fec_entry.reason) is no then
                give back nothing
            end
            set fec_nlen to utf8_byte_len_capped(fec_entry.name, TARFS_MAX_BLOB_BYTES)
            set fec_rlen to utf8_byte_len_capped(fec_entry.reason, MAX_PATH)
            if fec_nlen < 0 or fec_nlen > TARFS_MAX_BLOB_BYTES then
                give back nothing
            end
            if fec_rlen <= 0 or fec_rlen > MAX_PATH then
                give back nothing
            end
            set fec_out to push(fec_out, {line: fec_entry.line, name: fec_entry.name, reason: fec_entry.reason})
        end
        give back fec_out
    end

    to blocks_valid(v135_blocks, v135_size)
        set v135_meas to blocks_measure(v135_blocks, v135_size, TMPFS_VALIDATE_MAX_EXTENT_BYTES, MAX_FILE_EXTENTS)
        give back v135_meas.ok
    end

    to inode_blocks_equal(ibe_a, ibe_b)
        if is_list(ibe_a) is no or is_list(ibe_b) is no then
            give back no
        end
        if length(ibe_a) is not length(ibe_b) then
            give back no
        end
        set ibe_i to 0
        while ibe_i < length(ibe_a)
            set ibe_x to ibe_a[ibe_i]
            set ibe_y to ibe_b[ibe_i]
            if is_record(ibe_x) is no or is_record(ibe_y) is no then
                give back no
            end
            if ibe_x.start is not ibe_y.start or ibe_x.data is not ibe_y.data then
                give back no
            end
            if ibe_x.len is not nothing and ibe_y.len is not nothing then
                if ibe_x.len is not ibe_y.len then
                    give back no
                end
            end
            set ibe_i to ibe_i + 1
        end
        give back yes
    end

    to inode_equiv(ieq_a, ieq_b)
        if is_record(ieq_a) is no or is_record(ieq_b) is no then
            give back no
        end
        set ieq_stack to [{a: ieq_a, b: ieq_b}]
        set ieq_count to 0
        while length(ieq_stack) > 0
            set ieq_count to ieq_count + 1
            if ieq_count > TMPFS_MAX_INODES_LIMIT then
                give back no
            end
            set ieq_last to length(ieq_stack) - 1
            set ieq_f to ieq_stack[ieq_last]
            set ieq_stack to take(ieq_stack, ieq_last)
            set ieq_x to ieq_f.a
            set ieq_y to ieq_f.b
            if is_record(ieq_x) is no or is_record(ieq_y) is no then
                give back no
            end
            if is_list(ieq_x.children) is no or is_list(ieq_y.children) is no then
                give back no
            end
            if ieq_x.id is not ieq_y.id or ieq_x.kind is not ieq_y.kind or ieq_x.name is not ieq_y.name then
                give back no
            end
            if ieq_x.mode is not ieq_y.mode or ieq_x.size is not ieq_y.size or ieq_x.data is not ieq_y.data then
                give back no
            end
            if ieq_x.target is not ieq_y.target or ieq_x.dev_expose is not ieq_y.dev_expose then
                give back no
            end
            if inode_owner_id(ieq_x) is not inode_owner_id(ieq_y) then
                give back no
            end
            if inode_blocks_equal(ieq_x.blocks, ieq_y.blocks) is no then
                give back no
            end
            if length(ieq_x.children) is not length(ieq_y.children) then
                give back no
            end
            set ieq_i to 0
            while ieq_i < length(ieq_x.children)
                set ieq_stack to push(ieq_stack, {a: ieq_x.children[ieq_i], b: ieq_y.children[ieq_i]})
                set ieq_i to ieq_i + 1
            end
        end
        give back yes
    end

    to inode_name_valid(v134_name)
        if is_text(v134_name) is no then
            give back no
        end
        set v134_len to utf8_byte_len_capped(v134_name, MAX_NAME - 1)
        if v134_len <= 0 or v134_len >= MAX_NAME then
            give back no
        end
        if v134_name is "/" or v134_name is "." or v134_name is ".." then
            give back no
        end
        set v134_bytes to bytes_from_text(v134_name)
        if path_bytes_valid(v134_bytes) is no then
            give back no
        end
        set v134_i to 0
        while v134_i < length(v134_bytes)
            if v134_bytes[v134_i] is 47 then
                give back no
            end
            set v134_i to v134_i + 1
        end
        give back yes
    end

    to device_target_valid(vdt_target)
        if is_text(vdt_target) is no then
            give back no
        end
        set vdt_len_cap to utf8_byte_len_capped(vdt_target, MAX_NAME - 1)
        if vdt_len_cap <= 0 or vdt_len_cap >= MAX_NAME then
            give back no
        end
        set vdt_bytes to bytes_from_text(vdt_target)
        set vdt_len to length(vdt_bytes)
        if vdt_len <= 0 or vdt_len >= MAX_NAME then
            give back no
        end
        set vdt_i to 0
        while vdt_i < vdt_len
            if is_whole_number(vdt_bytes[vdt_i]) is no then
                give back no
            end
            set vdt_b to vdt_bytes[vdt_i]
            set vdt_ok to no
            if vdt_b >= 48 and vdt_b <= 57 then
                set vdt_ok to yes
            else if vdt_b >= 65 and vdt_b <= 90 then
                set vdt_ok to yes
            else if vdt_b >= 97 and vdt_b <= 122 then
                set vdt_ok to yes
            else if vdt_b is 95 or vdt_b is 45 then
                set vdt_ok to yes
            end
            if vdt_ok is no then
                give back no
            end
            set vdt_i to vdt_i + 1
        end
        give back yes
    end

    to inode_clone_impl(v161_inode, v161_depth, v161_require_root)
        if is_whole_number(v161_depth) is no or v161_depth < 0 or v161_depth > MAX_DEPTH then
            give back nothing
        end
        set v161_stack to [{kind: "enter", inode: v161_inode, depth: v161_depth}]
        set v161_built to []
        set v161_nodes to 0
        set v161_ids to []
        set v161_ext_bytes to 0
        set v161_ext_blocks to 0
        while length(v161_stack) > 0
            set v161_last to length(v161_stack) - 1
            set v161_task to v161_stack[v161_last]
            set v161_stack to take(v161_stack, v161_last)
            if is_record(v161_task) is no or is_text(v161_task.kind) is no then
                give back nothing
            end
            if v161_task.kind is "enter" then
                set v161_cur to v161_task.inode
                set v161_d to v161_task.depth
                if is_record(v161_cur) is no or is_whole_number(v161_d) is no then
                    give back nothing
                end
                if v161_d < 0 or v161_d > MAX_DEPTH then
                    give back nothing
                end
                if is_list(v161_cur.children) is no or is_list(v161_cur.blocks) is no then
                    give back nothing
                end
                if valid_integer(v161_cur.id, 1, MAX_BYTES) is no then
                    give back nothing
                end
                if is_text(v161_cur.kind) is no then
                    give back nothing
                end
                if v161_cur.kind is not "dir" and v161_cur.kind is not "file" and v161_cur.kind is not "dev" then
                    give back nothing
                end
                if is_text(v161_cur.name) is no then
                    give back nothing
                end
                if v161_d is 0 and v161_require_root is yes then
                    if v161_cur.kind is not "dir" or v161_cur.name is not "/" then
                        give back nothing
                    end
                else if v161_d is 0 and v161_cur.name is "/" then
                    if v161_cur.kind is not "dir" then
                        give back nothing
                    end
                else
                    if v161_cur.name is "/" then
                        give back nothing
                    end
                    if inode_name_valid(v161_cur.name) is no then
                        give back nothing
                    end
                end
                if valid_integer(v161_cur.mode, 0, 511) is no then
                    give back nothing
                end
                if valid_integer(v161_cur.size, 0, MAX_FILE_BYTES) is no then
                    give back nothing
                end
                if is_text(v161_cur.data) is no or is_text(v161_cur.target) is no then
                    give back nothing
                end
                if length(v161_cur.data) is not 0 then
                    give back nothing
                end
                set v161_tlen to utf8_byte_len_capped(v161_cur.target, MAX_PATH)
                if v161_tlen < 0 or v161_tlen > MAX_PATH then
                    give back nothing
                end
                if flag_ok(v161_cur.dev_expose) is no then
                    give back nothing
                end
                if inode_valid_owner(v161_cur) is no then
                    give back nothing
                end
                if v161_nodes >= TMPFS_MAX_INODES_LIMIT then
                    give back nothing
                end
                set v161_child_n to length(v161_cur.children)
                if v161_child_n > TMPFS_MAX_INODES_LIMIT or v161_child_n > TMPFS_MAX_INODES_LIMIT - v161_nodes - 1 then
                    give back nothing
                end
                if v161_child_n > 0 and v161_d >= MAX_DEPTH then
                    give back nothing
                end
                if v161_cur.kind is "file" then
                    if v161_child_n is not 0 or v161_cur.target is not "" then
                        give back nothing
                    end
                else if v161_cur.kind is "dev" then
                    if v161_child_n is not 0 or length(v161_cur.blocks) is not 0 then
                        give back nothing
                    end
                    if v161_cur.size is not 0 or v161_tlen <= 0 then
                        give back nothing
                    end
                    if device_target_valid(v161_cur.target) is no then
                        give back nothing
                    end
                else
                    if length(v161_cur.blocks) is not 0 or v161_child_n > TMPFS_MAX_INODES_LIMIT then
                        give back nothing
                    end
                    if v161_cur.target is not "" or v161_cur.size is not 0 then
                        give back nothing
                    end
                    set v161_names to []
                    for each v161_ch in v161_cur.children
                        if is_record(v161_ch) is no then
                            give back nothing
                        end
                        if inode_name_valid(v161_ch.name) is no then
                            give back nothing
                        end
                        set v161_names to push(v161_names, v161_ch.name)
                    end
                    set v161_names to sort(v161_names)
                    if sorted_has_dup(v161_names) is yes then
                        give back nothing
                    end
                end
                if v161_ext_bytes > TMPFS_VALIDATE_MAX_EXTENT_BYTES or v161_ext_blocks > TMPFS_VALIDATE_MAX_BLOCKS then
                    give back nothing
                end
                set v161_rem_bytes to TMPFS_VALIDATE_MAX_EXTENT_BYTES - v161_ext_bytes
                set v161_rem_blocks to TMPFS_VALIDATE_MAX_BLOCKS - v161_ext_blocks
                set v161_meas to blocks_measure(v161_cur.blocks, v161_cur.size, v161_rem_bytes, v161_rem_blocks)
                if v161_meas.ok is no then
                    give back nothing
                end
                set v161_ext_bytes to v161_ext_bytes + v161_meas.bytes
                set v161_ext_blocks to v161_ext_blocks + v161_meas.count
                set v161_blocks to []
                set v161_bi to 0
                while v161_bi < length(v161_cur.blocks)
                    set v161_bx to v161_cur.blocks[v161_bi]
                    set v161_blocks to push(v161_blocks, {start: v161_bx.start, data: v161_bx.data, len: v161_meas.lens[v161_bi]})
                    set v161_bi to v161_bi + 1
                end
                set v161_nodes to v161_nodes + 1
                set v161_ids to push(v161_ids, v161_cur.id)
                set v161_leave to {
                    kind: "leave",
                    child_n: v161_child_n,
                    id: v161_cur.id,
                    node_kind: v161_cur.kind,
                    name: v161_cur.name,
                    mode: v161_cur.mode,
                    size: v161_cur.size,
                    data: v161_cur.data,
                    blocks: v161_blocks,
                    target: v161_cur.target,
                    dev_expose: v161_cur.dev_expose,
                    owner_id: inode_owner_id(v161_cur)
                }
                set v161_stack to push(v161_stack, v161_leave)
                set v161_i to v161_child_n - 1
                while v161_i >= 0
                    set v161_stack to push(v161_stack, {kind: "enter", inode: v161_cur.children[v161_i], depth: v161_d + 1})
                    set v161_i to v161_i - 1
                end
            else if v161_task.kind is "leave" then
                set v161_cn to v161_task.child_n
                if is_whole_number(v161_cn) is no or v161_cn < 0 or length(v161_built) < v161_cn then
                    give back nothing
                end
                set v161_start to length(v161_built) - v161_cn
                set v161_kids to []
                set v161_j to v161_start
                while v161_j < length(v161_built)
                    set v161_kids to push(v161_kids, v161_built[v161_j])
                    set v161_j to v161_j + 1
                end
                set v161_built to take(v161_built, v161_start)
                set v161_node to {
                    id: v161_task.id,
                    kind: v161_task.node_kind,
                    name: v161_task.name,
                    mode: v161_task.mode,
                    size: v161_task.size,
                    data: v161_task.data,
                    blocks: v161_task.blocks,
                    children: v161_kids,
                    target: v161_task.target,
                    dev_expose: v161_task.dev_expose,
                    owner_id: v161_task.owner_id
                }
                set v161_built to push(v161_built, v161_node)
            else
                give back nothing
            end
        end
        if length(v161_built) is not 1 then
            give back nothing
        end
        set v161_ids to sort(v161_ids)
        if sorted_has_dup(v161_ids) is yes then
            give back nothing
        end
        give back v161_built[0]
    end

    to inode_clone_depth(v021_inode, v021_depth)
        give back inode_clone_impl(v021_inode, v021_depth, yes)
    end

    to inode_clone_subtree(v021s_inode)
        give back inode_clone_impl(v021s_inode, 0, no)
    end

    to inode_clone(v021_inode)
        give back inode_clone_impl(v021_inode, 0, no)
    end

    to inode_is_dir(v022_inode)
        if is_record(v022_inode) is no then
            give back no
        end
        if is_text(v022_inode.kind) is no then
            give back no
        end
        if v022_inode.kind is "dir" then
            give back yes
        end
        give back no
    end

    to inode_is_file(v023_inode)
        if is_record(v023_inode) is no then
            give back no
        end
        if is_text(v023_inode.kind) is no then
            give back no
        end
        if v023_inode.kind is "file" then
            give back yes
        end
        give back no
    end

    to inode_is_dev(v024_inode)
        if is_record(v024_inode) is no then
            give back no
        end
        if is_text(v024_inode.kind) is no then
            give back no
        end
        if v024_inode.kind is "dev" then
            give back yes
        end
        give back no
    end

    to mode_bit_on(v025_mode, v025_bit)
        if is_whole_number(v025_mode) is no then
            give back no
        end
        if v025_mode < 0 or v025_mode > 511 then
            give back no
        end
        if floor(v025_mode / v025_bit) mod 2 is 1 then
            give back yes
        end
        give back no
    end

    to mode_readable(v026_mode)
        if is_whole_number(v026_mode) is no then
            give back no
        end
        if v026_mode < 0 or v026_mode > 511 then
            give back no
        end
        if mode_bit_on(v026_mode, 256) is yes then
            give back yes
        end
        give back no
    end

    to mode_writable(v027_mode)
        if is_whole_number(v027_mode) is no then
            give back no
        end
        if v027_mode < 0 or v027_mode > 511 then
            give back no
        end
        if mode_bit_on(v027_mode, 128) is yes then
            give back yes
        end
        give back no
    end

    to mode_executable(v027b_mode)
        if is_whole_number(v027b_mode) is no then
            give back no
        end
        if v027b_mode < 0 or v027b_mode > 511 then
            give back no
        end
        if mode_bit_on(v027b_mode, 64) is yes then
            give back yes
        end
        give back no
    end

    to dir_child_index(v028_inode, v028_name)
        if is_record(v028_inode) is no then
            give back -1
        end
        if is_list(v028_inode.children) is no then
            give back -1
        end
        set v028_i to 0
        for each v028_child in v028_inode.children
            if is_record(v028_child) is yes then
                if v028_child.name is v028_name then
                    give back v028_i
                end
            end
            set v028_i to v028_i + 1
        end
        give back -1
    end

    to dir_has_child(v029_inode, v029_name)
        if dir_child_index(v029_inode, v029_name) >= 0 then
            give back yes
        end
        give back no
    end

    to dir_add_child(v030_inode, v030_child)
        if is_record(v030_inode) is no or is_record(v030_child) is no then
            give back {ok: no, inode: v030_inode, reason: "bad_fs"}
        end
        if dir_has_child(v030_inode, v030_child.name) then
            give back {ok: no, inode: v030_inode, reason: "exists"}
        end
        set v030_new_inode_dir to inode_clone_subtree(v030_inode)
        if v030_new_inode_dir is nothing then
            give back {ok: no, inode: v030_inode, reason: "bad_fs"}
        end
        set v030_new_inode_dir.children to push(v030_new_inode_dir.children, v030_child)
        give back {ok: yes, inode: v030_new_inode_dir, reason: "ok"}
    end

    to dir_replace_child(v031_inode, v031_name, v031_child)
        if is_record(v031_inode) is no or is_record(v031_child) is no then
            give back {ok: no, inode: v031_inode, reason: "bad_fs"}
        end
        set v031_idx to dir_child_index(v031_inode, v031_name)
        if v031_idx < 0 then
            give back {ok: no, inode: v031_inode, reason: "not_found"}
        end
        set v031_new_inode_dir to inode_clone_subtree(v031_inode)
        if v031_new_inode_dir is nothing then
            give back {ok: no, inode: v031_inode, reason: "bad_fs"}
        end
        set v031_new_inode_dir.children to list_set(v031_new_inode_dir.children, v031_idx, v031_child)
        give back {ok: yes, inode: v031_new_inode_dir, reason: "ok"}
    end

    to dir_remove_child(v032_inode, v032_name)
        if is_record(v032_inode) is no then
            give back {ok: no, inode: v032_inode, reason: "bad_fs"}
        end
        set v032_idx to dir_child_index(v032_inode, v032_name)
        if v032_idx < 0 then
            give back {ok: no, inode: v032_inode, reason: "not_found"}
        end
        set v032_out to []
        set v032_i to 0
        for each v032_child in v032_inode.children
            if v032_i is not v032_idx then
                set v032_out to push(v032_out, v032_child)
            end
            set v032_i to v032_i + 1
        end
        set v032_new_inode_dir to inode_clone_subtree(v032_inode)
        if v032_new_inode_dir is nothing then
            give back {ok: no, inode: v032_inode, reason: "bad_fs"}
        end
        set v032_new_inode_dir.children to v032_out
        give back {ok: yes, inode: v032_new_inode_dir, reason: "ok"}
    end

    to next_fs_id()
        set nf_attempt to 0
        while nf_attempt < 8
            set nf_uuid to uuid.generate()
            if is_text(nf_uuid) is yes then
                set nf_digest to hash.sha256(nf_uuid)
                if is_text(nf_digest) is yes and length(nf_digest) is 64 then
                    set nf_bytes to hex.decode(nf_digest)
                    if is_list(nf_bytes) is yes and length(nf_bytes) is 32 then
                        set nf_valid to yes
                        set nf_mix to [0, 0, 0, 0, 0, 0, 0]
                        set nf_i to 0
                        while nf_i < 32
                            set nf_b to nf_bytes[nf_i]
                            if is_whole_number(nf_b) is no or nf_b < 0 or nf_b > 255 then
                                set nf_valid to no
                            else if floor(nf_b) is not nf_b then
                                set nf_valid to no
                            else
                                set nf_lane to nf_i mod 7
                                set nf_old to nf_mix[nf_lane]
                                set nf_mix to list_set(nf_mix, nf_lane, (nf_old * 131 + nf_b + nf_i) mod 256)
                            end
                            set nf_i to nf_i + 1
                        end
                        if nf_valid is yes then
                            set nf_id to 0
                            set nf_i to 0
                            while nf_i < 6
                                set nf_id to nf_id * 256 + nf_mix[nf_i]
                                set nf_i to nf_i + 1
                            end
                            set nf_id to nf_id * 32 + floor(nf_mix[6] / 8)
                            if valid_integer(nf_id, 1, MAX_BYTES) is yes then
                                give back nf_id
                            end
                        end
                    end
                end
            end
            set nf_attempt to nf_attempt + 1
        end
        give back 0
    end

    to new_fs_with_id(v033_name, v033_fsid)
        if is_text(v033_name) is no then
            give back nothing
        end
        if valid_integer(v033_fsid, 1, MAX_BYTES) is no then
            give back nothing
        end
        set v033_root to new_inode(1, "dir", "/", 493)
        if is_record(v033_root) is no then
            give back nothing
        end
        give back {
            kind: "vfs",
            name: v033_name,
            next_inode: 2,
            root: v033_root,
            mounts: [],
            detached: [],
            fds: [],
            next_fd: 0,
            stat_opens: 0,
            stat_reads: 0,
            stat_writes: 0,
            stat_closes: 0,
            max_bytes: TMPFS_MAX_BYTES_LIMIT,
            bytes_used: 0,
            bytes_peak: 0,
            max_inodes: TMPFS_MAX_INODES_LIMIT,
            inodes_used: 1,
            external_ref_ok: no,
            external_refs: [],
            fs_id: v033_fsid,
            caller_id: 0,
            ok: yes,
            reason: "ok",
            import_ok: yes,
            import_errors: [],
            import_error_count: 0,
            errors: [],
            error_count: 0
        }
    end

    to new_fs(v033_name)
        if is_text(v033_name) is no then
            give back nothing
        end
        set v033_fsid to next_fs_id()
        if valid_integer(v033_fsid, 1, MAX_BYTES) is no then
            give back nothing
        end
        give back new_fs_with_id(v033_name, v033_fsid)
    end

    to fd_entry_clone(v125_entry)
        if v125_entry is nothing then
            give back nothing
        end
        if is_record(v125_entry) is no then
            give back nothing
        end
        set v125_inode to v125_entry.inode
        if v125_entry.inode is not nothing then
            if is_record(v125_entry.inode) is no then
                give back nothing
            end
            set v125_inode to inode_clone_subtree(v125_entry.inode)
            if v125_inode is nothing then
                give back nothing
            end
        end
        give back {
            fd: v125_entry.fd,
            path: v125_entry.path,
            flags: v125_entry.flags,
            offset: v125_entry.offset,
            open: v125_entry.open,
            inode: v125_inode,
            fs_id: v125_entry.fs_id,
            mount_path: v125_entry.mount_path,
            mounted: v125_entry.mounted,
            rel_path: v125_entry.rel_path
        }
    end

    to fd_table_clone(v126_table)
        if is_record(v126_table) is no then
            give back nothing
        end
        if valid_integer(v126_table.limit, 1, MAX_FDS) is no then
            give back nothing
        end
        if is_list(v126_table.slots) is no then
            give back nothing
        end
        if length(v126_table.slots) is not v126_table.limit then
            give back nothing
        end
        if valid_integer(v126_table.open_count, 0, v126_table.limit) is no then
            give back nothing
        end
        set v126_slots to []
        for each v126_slot in v126_table.slots
            set v126_slot_clone to fd_entry_clone(v126_slot)
            if v126_slot is not nothing and v126_slot_clone is nothing then
                give back nothing
            end
            set v126_slots to push(v126_slots, v126_slot_clone)
        end
        give back {limit: v126_table.limit, slots: v126_slots, open_count: v126_table.open_count}
    end

    to fs_clone_depth(v034_fs, v128_depth, v128_budget)
        if is_record(v034_fs) is no or is_whole_number(v128_depth) is no or is_whole_number(v128_budget) is no then
            give back nothing
        end
        if v128_depth < 0 or v128_depth > MAX_COPY_DEPTH then
            give back nothing
        end
        if v128_budget < 1 or v128_budget > MAX_COPY_FS then
            give back nothing
        end
        set v171_stack to [{kind: "enter", fs: v034_fs, depth: v128_depth}]
        set v171_built to []
        set v171_nodes to 0
        while length(v171_stack) > 0
            set v171_last to length(v171_stack) - 1
            set v171_task to v171_stack[v171_last]
            set v171_stack to take(v171_stack, v171_last)
            if is_record(v171_task) is no or is_text(v171_task.kind) is no then
                give back nothing
            end
            if v171_task.kind is "enter" then
                set v171_cur to v171_task.fs
                set v171_d to v171_task.depth
                if v171_d < 0 or v171_d > MAX_COPY_DEPTH then
                    give back nothing
                end
                if v171_nodes >= v128_budget or v171_nodes >= MAX_COPY_FS then
                    give back nothing
                end
                if is_record(v171_cur) is no then
                    give back nothing
                end
                if is_list(v171_cur.mounts) is no then
                    give back nothing
                end
                if length(v171_cur.mounts) > 64 then
                    give back nothing
                end
                if is_record(v171_cur.root) is no or is_record(v171_cur.fds) is no then
                    give back nothing
                end
                if valid_integer(v171_cur.caller_id, 0, MAX_BYTES) is no then
                    give back nothing
                end
                set v171_det_n to 0
                if is_list(v171_cur.detached) is yes then
                    set v171_det_n to length(v171_cur.detached)
                else if v171_cur.detached is not nothing then
                    give back nothing
                end
                if v171_det_n > 64 then
                    give back nothing
                end
                set v171_child_n to length(v171_cur.mounts) + v171_det_n
                set v171_paths to []
                for each v171_m in v171_cur.mounts
                    if is_record(v171_m) is no or is_record(v171_m.fs) is no or is_text(v171_m.path) is no then
                        give back nothing
                    end
                    set v171_paths to push(v171_paths, v171_m.path)
                end
                set v171_root to inode_clone_depth(v171_cur.root, 0)
                if v171_root is nothing then
                    give back nothing
                end
                set v171_fds to fd_table_clone(v171_cur.fds)
                if v171_fds is nothing then
                    give back nothing
                end
                set v171_erefs to external_refs_clone(v171_cur.external_refs)
                if v171_erefs is nothing then
                    give back nothing
                end
                set v171_imports to fs_errors_clone(v171_cur.import_errors)
                if v171_imports is nothing then
                    give back nothing
                end
                set v171_errs to fs_errors_clone(v171_cur.errors)
                if v171_errs is nothing then
                    give back nothing
                end
                if valid_integer(v171_cur.import_error_count, 0, TARFS_MAX_IMPORT_LINES) is no or valid_integer(v171_cur.error_count, 0, TARFS_MAX_IMPORT_LINES) is no then
                    give back nothing
                end
                if v171_cur.import_error_count is not length(v171_imports) or v171_cur.error_count is not length(v171_errs) then
                    give back nothing
                end
                if length(v171_errs) is not length(v171_imports) then
                    give back nothing
                end
                set v171_ei to 0
                while v171_ei < length(v171_imports)
                    set v171_ie to v171_imports[v171_ei]
                    set v171_ee to v171_errs[v171_ei]
                    if v171_ie.line is not v171_ee.line or v171_ie.name is not v171_ee.name or v171_ie.reason is not v171_ee.reason then
                        give back nothing
                    end
                    set v171_ei to v171_ei + 1
                end
                set v171_nodes to v171_nodes + 1
                set v171_leave to {
                    kind: "leave",
                    child_n: v171_child_n,
                    paths: v171_paths,
                    kind_name: v171_cur.kind,
                    name: v171_cur.name,
                    next_inode: v171_cur.next_inode,
                    root: v171_root,
                    fds: v171_fds,
                    next_fd: v171_cur.next_fd,
                    stat_opens: v171_cur.stat_opens,
                    stat_reads: v171_cur.stat_reads,
                    stat_writes: v171_cur.stat_writes,
                    stat_closes: v171_cur.stat_closes,
                    max_bytes: v171_cur.max_bytes,
                    bytes_used: v171_cur.bytes_used,
                    bytes_peak: v171_cur.bytes_peak,
                    max_inodes: v171_cur.max_inodes,
                    inodes_used: v171_cur.inodes_used,
                    external_ref_ok: v171_cur.external_ref_ok,
                    external_refs: v171_erefs,
                    fs_id: v171_cur.fs_id,
                    caller_id: fs_caller_id(v171_cur),
                    ok: v171_cur.ok,
                    reason: v171_cur.reason,
                    import_ok: v171_cur.import_ok,
                    import_errors: v171_imports,
                    import_error_count: v171_cur.import_error_count,
                    errors: v171_errs,
                    error_count: v171_cur.error_count
                }
                set v171_stack to push(v171_stack, v171_leave)
                if is_list(v171_cur.detached) is yes then
                    set v171_i to v171_det_n - 1
                    while v171_i >= 0
                        set v171_di to v171_cur.detached[v171_i]
                        if is_record(v171_di) is no then
                            give back nothing
                        end
                        set v171_stack to push(v171_stack, {kind: "enter", fs: v171_di, depth: v171_d + 1})
                        set v171_i to v171_i - 1
                    end
                end
                set v171_i to length(v171_cur.mounts) - 1
                while v171_i >= 0
                    set v171_ci to v171_cur.mounts[v171_i]
                    set v171_stack to push(v171_stack, {kind: "enter", fs: v171_ci.fs, depth: v171_d + 1})
                    set v171_i to v171_i - 1
                end
            else if v171_task.kind is "leave" then
                set v171_cn to v171_task.child_n
                set v171_mount_n to length(v171_task.paths)
                if is_whole_number(v171_cn) is no or v171_cn < 0 or length(v171_built) < v171_cn or v171_mount_n > v171_cn then
                    give back nothing
                end
                set v171_start to length(v171_built) - v171_cn
                set v171_mounts to []
                set v171_j to 0
                while v171_j < v171_mount_n
                    set v171_mounts to push(v171_mounts, {path: v171_task.paths[v171_j], fs: v171_built[v171_start + v171_j]})
                    set v171_j to v171_j + 1
                end
                set v171_detached to []
                while v171_j < v171_cn
                    set v171_detached to push(v171_detached, v171_built[v171_start + v171_j])
                    set v171_j to v171_j + 1
                end
                set v171_built to take(v171_built, v171_start)
                set v171_out to {
                    kind: v171_task.kind_name,
                    name: v171_task.name,
                    next_inode: v171_task.next_inode,
                    root: v171_task.root,
                    mounts: v171_mounts,
                    detached: v171_detached,
                    fds: v171_task.fds,
                    next_fd: v171_task.next_fd,
                    stat_opens: v171_task.stat_opens,
                    stat_reads: v171_task.stat_reads,
                    stat_writes: v171_task.stat_writes,
                    stat_closes: v171_task.stat_closes,
                    max_bytes: v171_task.max_bytes,
                    bytes_used: v171_task.bytes_used,
                    bytes_peak: v171_task.bytes_peak,
                    max_inodes: v171_task.max_inodes,
                    inodes_used: v171_task.inodes_used,
                    external_ref_ok: v171_task.external_ref_ok,
                    external_refs: v171_task.external_refs,
                    fs_id: v171_task.fs_id,
                    caller_id: v171_task.caller_id,
                    ok: v171_task.ok,
                    reason: v171_task.reason,
                    import_ok: v171_task.import_ok,
                    import_errors: fs_errors_clone(v171_task.import_errors),
                    import_error_count: v171_task.import_error_count,
                    errors: fs_errors_clone(v171_task.errors),
                    error_count: v171_task.error_count
                }
                set v171_built to push(v171_built, v171_out)
            else
                give back nothing
            end
        end
        if length(v171_built) is not 1 then
            give back nothing
        end
        give back v171_built[0]
    end

    to sorted_contains_num(sc_items, sc_value)
        set sc_lo to 0
        set sc_hi to length(sc_items) - 1
        while sc_lo <= sc_hi
            set sc_mid to floor((sc_lo + sc_hi) / 2)
            set sc_v to sc_items[sc_mid]
            if sc_v is sc_value then
                give back yes
            end
            if sc_v < sc_value then
                set sc_lo to sc_mid + 1
            else
                set sc_hi to sc_mid - 1
            end
        end
        give back no
    end
    to inode_check_tree_mode(v153_inode, v153_depth, v153_require_root_name, v153_budget_bytes, v153_budget_blocks, v153_fast)
        if is_whole_number(v153_budget_bytes) is no or is_whole_number(v153_budget_blocks) is no then
            give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
        end
        if v153_budget_bytes < 0 or v153_budget_blocks < 0 then
            give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
        end
        set v153_ids to []
        set v153_bytes to 0
        set v153_ext_bytes to 0
        set v153_ext_blocks to 0
        set v153_stack to [{node: v153_inode, depth: v153_depth, req: v153_require_root_name}]
        while length(v153_stack) > 0
            if length(v153_ids) >= TMPFS_MAX_INODES_LIMIT then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            set v153_last to length(v153_stack) - 1
            set v153_frame to v153_stack[v153_last]
            set v153_stack to take(v153_stack, v153_last)
            set v153_node to v153_frame.node
            set v153_d to v153_frame.depth
            set v153_req to v153_frame.req
            if v153_d > MAX_DEPTH then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if is_record(v153_node) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if valid_integer(v153_node.id, 1, MAX_BYTES) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            set v153_ids to push(v153_ids, v153_node.id)
            if is_text(v153_node.kind) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if v153_node.kind is not "dir" and v153_node.kind is not "file" and v153_node.kind is not "dev" then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if is_text(v153_node.name) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if v153_d is 0 and v153_req is yes then
                if v153_node.name is not "/" or v153_node.kind is not "dir" then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
            else if v153_d is 0 and v153_node.name is "/" then
                if v153_node.kind is not "dir" then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
            else
                if inode_name_valid(v153_node.name) is no then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
            end
            if valid_integer(v153_node.mode, 0, 511) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if valid_integer(v153_node.size, 0, MAX_FILE_BYTES) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if is_text(v153_node.data) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if length(v153_node.data) is not 0 then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if is_text(v153_node.target) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            set v153_tlen to utf8_byte_len_capped(v153_node.target, MAX_PATH)
            if v153_tlen < 0 or v153_tlen > MAX_PATH then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if flag_ok(v153_node.dev_expose) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if inode_valid_owner(v153_node) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if is_list(v153_node.children) is no or is_list(v153_node.blocks) is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if v153_ext_bytes > v153_budget_bytes or v153_ext_blocks > v153_budget_blocks then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            if v153_fast is yes then
                set v153_meas to blocks_measure_fast(v153_node.blocks, v153_node.size, v153_budget_bytes - v153_ext_bytes, v153_budget_blocks - v153_ext_blocks)
            else
                set v153_meas to blocks_measure(v153_node.blocks, v153_node.size, v153_budget_bytes - v153_ext_bytes, v153_budget_blocks - v153_ext_blocks)
            end
            if v153_meas.ok is no then
                give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
            end
            set v153_ext_bytes to v153_ext_bytes + v153_meas.bytes
            set v153_ext_blocks to v153_ext_blocks + v153_meas.count
            if v153_node.kind is "file" then
                set v153_bytes to v153_bytes + v153_node.size
            end
            if v153_node.kind is "file" then
                if length(v153_node.children) is not 0 or v153_node.target is not "" then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
            else if v153_node.kind is "dev" then
                if length(v153_node.children) is not 0 or length(v153_node.blocks) is not 0 then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
                if v153_tlen <= 0 or v153_node.size is not 0 then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
                if device_target_valid(v153_node.target) is no then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
            else
                if length(v153_node.blocks) is not 0 or length(v153_node.children) > TMPFS_MAX_INODES_LIMIT then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
                if v153_node.target is not "" or v153_node.size is not 0 then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
                set v153_names to []
                for each v153_child in v153_node.children
                    if is_record(v153_child) is no then
                        give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                    end
                    if inode_name_valid(v153_child.name) is no then
                        give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                    end
                    set v153_names to push(v153_names, v153_child.name)
                end
                set v153_names to sort(v153_names)
                if sorted_has_dup(v153_names) is yes then
                    give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                end
                for each v153_child in v153_node.children
                    if length(v153_ids) + length(v153_stack) >= TMPFS_MAX_INODES_LIMIT then
                        give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
                    end
                    set v153_stack to push(v153_stack, {node: v153_child, depth: v153_d + 1, req: no})
                end
            end
        end
        set v153_sorted to sort(v153_ids)
        if sorted_has_dup(v153_sorted) is yes then
            give back {ok: no, ids: [], bytes: 0, ext_bytes: 0, ext_blocks: 0}
        end
        give back {ok: yes, ids: v153_sorted, bytes: v153_bytes, ext_bytes: v153_ext_bytes, ext_blocks: v153_ext_blocks}
    end
    to inode_check_tree_budget(v153_inode, v153_depth, v153_require_root_name, v153_budget_bytes, v153_budget_blocks)
        give back inode_check_tree_mode(v153_inode, v153_depth, v153_require_root_name, v153_budget_bytes, v153_budget_blocks, no)
    end
    to inode_check_tree_fast_budget(v153f_inode, v153f_depth, v153f_require_root_name, v153f_budget_bytes, v153f_budget_blocks)
        give back inode_check_tree_mode(v153f_inode, v153f_depth, v153f_require_root_name, v153f_budget_bytes, v153f_budget_blocks, yes)
    end
    to inode_check_tree(v153_inode, v153_depth, v153_require_root_name)
        give back inode_check_tree_budget(v153_inode, v153_depth, v153_require_root_name, TMPFS_VALIDATE_MAX_EXTENT_BYTES, TMPFS_VALIDATE_MAX_BLOCKS)
    end
    to valid_inode_ids(v154_inode, v154_require_root_name)
        give back inode_check_tree(v154_inode, 0, v154_require_root_name)
    end
    to valid_inode(v155_inode)
        set v155_res to valid_inode_ids(v155_inode, no)
        give back v155_res.ok
    end
    to tree_contains_id(tc_root, tc_id)
        if is_record(tc_root) is no or is_list(tc_root.children) is no or is_whole_number(tc_id) is no then
            give back no
        end
        set tc_stack to [{node: tc_root, depth: 0}]
        set tc_seen to []
        set tc_nodes to 0
        while length(tc_stack) > 0
            if tc_nodes >= TMPFS_MAX_INODES_LIMIT then
                give back no
            end
            set tc_last to length(tc_stack) - 1
            set tc_frame to tc_stack[tc_last]
            set tc_stack to take(tc_stack, tc_last)
            set tc_cur to tc_frame.node
            set tc_d to tc_frame.depth
            if is_whole_number(tc_d) is no or tc_d < 0 or tc_d > MAX_DEPTH then
                give back no
            end
            if is_record(tc_cur) is no then
                give back no
            end
            if is_whole_number(tc_cur.id) is no then
                give back no
            end
            if tc_cur.id < 1 or tc_cur.id > MAX_BYTES then
                give back no
            end
            if contains(tc_seen, tc_cur.id) is yes then
                give back no
            end
            set tc_seen to push(tc_seen, tc_cur.id)
            set tc_nodes to tc_nodes + 1
            if tc_cur.id is tc_id then
                give back yes
            end
            if is_list(tc_cur.children) is no then
                give back no
            end
            if length(tc_cur.children) > TMPFS_MAX_INODES_LIMIT then
                give back no
            end
            if length(tc_seen) + length(tc_stack) + length(tc_cur.children) > TMPFS_MAX_INODES_LIMIT then
                give back no
            end
            for each tc_ch in tc_cur.children
                set tc_stack to push(tc_stack, {node: tc_ch, depth: tc_d + 1})
            end
        end
        give back no
    end
    to find_mount_fs_by_path(fmp_fs, fmp_path)
        if is_record(fmp_fs) is no or is_list(fmp_fs.mounts) is no then
            give back nothing
        end
        if is_text(fmp_path) is no then
            give back nothing
        end
        set fmp_cur to fmp_fs
        set fmp_rem to fmp_path
        set fmp_depth to 0
        while fmp_depth <= 8
            set fmp_best to nothing
            set fmp_best_len to -1
            for each fmp_m in fmp_cur.mounts
                if is_record(fmp_m) is yes and is_text(fmp_m.path) is yes and is_record(fmp_m.fs) is yes then
                    set fmp_match to no
                    if fmp_rem is fmp_m.path then
                        set fmp_match to yes
                    else if starts_with(fmp_rem, fmp_m.path + "/") is yes then
                        set fmp_match to yes
                    end
                    if fmp_match is yes then
                        set fmp_mlen to str_len(fmp_m.path)
                        if fmp_mlen > fmp_best_len then
                            set fmp_best to fmp_m
                            set fmp_best_len to fmp_mlen
                        end
                    end
                end
            end
            if fmp_best is nothing then
                give back nothing
            end
            if fmp_rem is fmp_best.path then
                give back fmp_best.fs
            end
            if starts_with(fmp_rem, fmp_best.path + "/") is no then
                give back nothing
            end
            set fmp_suffix_res to str_slice_checked(fmp_rem, str_len(fmp_best.path), str_len(fmp_rem) - str_len(fmp_best.path))
            if fmp_suffix_res.ok is no or fmp_suffix_res.data is "" then
                give back nothing
            end
            set fmp_suffix to fmp_suffix_res.data
            set fmp_cur to fmp_best.fs
            set fmp_rem to fmp_suffix
            set fmp_depth to fmp_depth + 1
        end
        give back nothing
    end
    to valid_fd_entry(v137_entry, v137_limit, v137_index)
        if v137_entry is nothing then
            give back yes
        end
        if is_record(v137_entry) is no then
            give back no
        end
        if valid_integer(v137_entry.fd, 0, v137_limit - 1) is no then
            give back no
        end
        if v137_entry.fd is not v137_index then
            give back no
        end
        if is_text(v137_entry.path) is no then
            give back no
        end
        set v137_pp to path_prepare(v137_entry.path)
        if v137_pp.ok is no then
            give back no
        end
        if v137_pp.path is not v137_entry.path then
            give back no
        end
        if valid_integer(v137_entry.flags, 0, 3) is no then
            give back no
        end
        if valid_integer(v137_entry.offset, 0, MAX_FILE_BYTES) is no then
            give back no
        end
        if flag_ok(v137_entry.open) is no then
            give back no
        end
        if is_text(v137_entry.mount_path) is no then
            give back no
        end
        if is_text(v137_entry.rel_path) is no then
            give back no
        end
        if flag_ok(v137_entry.mounted) is no then
            give back no
        end
        if valid_integer(v137_entry.fs_id, 0 - 1, MAX_BYTES) is no then
            give back no
        end
        if v137_entry.inode is nothing then
            if v137_entry.open is not no or v137_entry.fs_id is not 0 - 1 or v137_entry.mounted is not no then
                give back no
            end
            if v137_entry.mount_path is not "" or v137_entry.rel_path is not v137_entry.path then
                give back no
            end
            give back yes
        end
        if v137_entry.open is not yes then
            give back no
        end
        if valid_integer(v137_entry.fs_id, 1, MAX_BYTES) is no then
            give back no
        end
        set v137_inode_res to valid_inode_ids(v137_entry.inode, no)
        if v137_inode_res.ok is no then
            give back no
        end
        if v137_entry.mounted is yes then
            set v137_mp to path_prepare(v137_entry.mount_path)
            if v137_mp.ok is no or v137_mp.path is not v137_entry.mount_path or v137_entry.mount_path is "/" then
                give back no
            end
            set v137_rp to path_prepare(v137_entry.rel_path)
            if v137_rp.ok is no or v137_rp.path is not v137_entry.rel_path then
                give back no
            end
            set v137_expected to v137_entry.mount_path + v137_entry.rel_path
            if v137_entry.rel_path is "/" then
                set v137_expected to v137_entry.mount_path
            end
            if v137_entry.path is not v137_expected then
                give back no
            end
        else
            if v137_entry.mount_path is not "" then
                give back no
            end
            set v137_rp2 to path_prepare(v137_entry.rel_path)
            if v137_rp2.ok is no or v137_rp2.path is not v137_entry.rel_path or v137_entry.rel_path is not v137_entry.path then
                give back no
            end
        end
        give back yes
    end
    to tree_lookup_unchecked(tr_fs, tr_path)
        if is_record(tr_fs) is no or is_record(tr_fs.root) is no then
            give back {ok: no, inode: nothing, path: "", reason: "bad_fs"}
        end
        if is_text(tr_fs.root.kind) is no or is_list(tr_fs.root.children) is no then
            give back {ok: no, inode: nothing, path: "", reason: "bad_fs"}
        end
        if tr_fs.root.kind is not "dir" then
            give back {ok: no, inode: nothing, path: "", reason: "bad_fs"}
        end
        set tr_prep to path_prepare(tr_path)
        if tr_prep.ok is no then
            give back {ok: no, inode: nothing, path: "", reason: tr_prep.reason}
        end
        set tr_norm to tr_prep.path
        set tr_cur to tr_fs.root
        if is_record(tr_cur) is no then
            give back {ok: no, inode: nothing, path: tr_norm, reason: "bad_fs"}
        end
        if tr_norm is "/" then
            give back {ok: yes, inode: tr_cur, path: tr_norm, reason: "ok"}
        end
        set tr_parts to path_parts(tr_norm)
        for each tr_name in tr_parts
            if is_record(tr_cur) is no or is_text(tr_cur.kind) is no or is_list(tr_cur.children) is no then
                give back {ok: no, inode: nothing, path: tr_norm, reason: "bad_fs"}
            end
            if tr_cur.kind is not "dir" then
                give back {ok: no, inode: nothing, path: tr_norm, reason: "not_found"}
            end
            set tr_idx to dir_child_index(tr_cur, tr_name)
            if tr_idx < 0 then
                give back {ok: no, inode: nothing, path: tr_norm, reason: "not_found"}
            end
            set tr_cur to tr_cur.children[tr_idx]
            if is_record(tr_cur) is no or is_text(tr_cur.kind) is no then
                give back {ok: no, inode: nothing, path: tr_norm, reason: "bad_fs"}
            end
        end
        if is_record(tr_cur) is no or is_text(tr_cur.kind) is no then
            give back {ok: no, inode: nothing, path: tr_norm, reason: "bad_fs"}
        end
        give back {ok: yes, inode: tr_cur, path: tr_norm, reason: "ok"}
    end
    to valid_fd_table_full(v138_table)
        if is_record(v138_table) is no then
            give back no
        end
        if valid_integer(v138_table.limit, 1, MAX_FDS) is no then
            give back no
        end
        if is_list(v138_table.slots) is no then
            give back no
        end
        if length(v138_table.slots) is not v138_table.limit then
            give back no
        end
        if valid_integer(v138_table.open_count, 0, v138_table.limit) is no then
            give back no
        end
        set v138_count to 0
        set v138_i to 0
        for each v138_slot in v138_table.slots
            if valid_fd_entry(v138_slot, v138_table.limit, v138_i) is no then
                give back no
            end
            if v138_slot is not nothing then
                if v138_slot.open is yes then
                    set v138_count to v138_count + 1
                end
            end
            set v138_i to v138_i + 1
        end
        if v138_count is not v138_table.open_count then
            give back no
        end
        give back yes
    end
    to inode_storage_bytes(v144_inode)
        if is_record(v144_inode) is no then
            give back 0
        end
        if v144_inode.kind is "file" then
            if valid_integer(v144_inode.size, 0, MAX_FILE_BYTES) is yes then
                give back v144_inode.size
            end
        end
        give back 0
    end
    to fs_find_by_id_in_tree(ff_root, ff_want_id)
        if is_record(ff_root) is no or is_whole_number(ff_want_id) is no then
            give back nothing
        end
        set ff_stack to [{fs: ff_root, depth: 0}]
        set ff_seen to []
        set ff_nodes to 0
        while length(ff_stack) > 0
            if ff_nodes >= 512 then
                give back nothing
            end
            set ff_last to length(ff_stack) - 1
            set ff_frame to ff_stack[ff_last]
            set ff_stack to take(ff_stack, ff_last)
            set ff_cur to ff_frame.fs
            set ff_d to ff_frame.depth
            if ff_d > 8 or is_record(ff_cur) is no then
                give back nothing
            end
            set ff_nodes to ff_nodes + 1
            if valid_integer(ff_cur.fs_id, 1, MAX_BYTES) is yes then
                if ff_cur.fs_id is ff_want_id then
                    give back ff_cur
                end
                if contains(ff_seen, ff_cur.fs_id) is no then
                    set ff_seen to push(ff_seen, ff_cur.fs_id)
                    if is_list(ff_cur.mounts) is yes then
                        for each ff_m in ff_cur.mounts
                            if is_record(ff_m) is yes and is_record(ff_m.fs) is yes then
                                set ff_stack to push(ff_stack, {fs: ff_m.fs, depth: ff_d + 1})
                            end
                        end
                    end
                    if is_list(ff_cur.detached) is yes then
                        for each ff_det in ff_cur.detached
                            if is_record(ff_det) is yes then
                                set ff_stack to push(ff_stack, {fs: ff_det, depth: ff_d + 1})
                            end
                        end
                    end
                end
            end
        end
        give back nothing
    end
    to fs_error_entry_valid(fe_entry)
        if is_record(fe_entry) is no then
            give back no
        end
        if valid_integer(fe_entry.line, 0, TARFS_MAX_IMPORT_LINES) is no then
            give back no
        end
        if is_text(fe_entry.name) is no then
            give back no
        end
        set fe_nlen to utf8_byte_len_capped(fe_entry.name, TARFS_MAX_BLOB_BYTES)
        if fe_nlen < 0 or fe_nlen > TARFS_MAX_BLOB_BYTES then
            give back no
        end
        if is_text(fe_entry.reason) is no then
            give back no
        end
        set fe_rlen to utf8_byte_len_capped(fe_entry.reason, MAX_PATH)
        if fe_rlen <= 0 or fe_rlen > MAX_PATH then
            give back no
        end
        give back yes
    end
    to fs_error_list_valid(fl_list)
        if is_list(fl_list) is no then
            give back no
        end
        if length(fl_list) > TARFS_MAX_IMPORT_LINES then
            give back no
        end
        for each fl_entry in fl_list
            if fs_error_entry_valid(fl_entry) is no then
                give back no
            end
        end
        give back yes
    end
    to fs_meta_valid(fm_fs)
        if flag_ok(fm_fs.ok) is no then
            give back no
        end
        if is_text(fm_fs.reason) is no then
            give back no
        end
        set fm_rlen to utf8_byte_len_capped(fm_fs.reason, MAX_PATH)
        if fm_rlen <= 0 or fm_rlen > MAX_PATH then
            give back no
        end
        if flag_ok(fm_fs.import_ok) is no then
            give back no
        end
        if fs_error_list_valid(fm_fs.import_errors) is no then
            give back no
        end
        if valid_integer(fm_fs.import_error_count, 0, TARFS_MAX_IMPORT_LINES) is no then
            give back no
        end
        if fm_fs.import_error_count is not length(fm_fs.import_errors) then
            give back no
        end
        if fm_fs.import_ok is yes then
            if length(fm_fs.import_errors) is not 0 then
                give back no
            end
        else
            if length(fm_fs.import_errors) is 0 then
                give back no
            end
        end
        if fs_error_list_valid(fm_fs.errors) is no then
            give back no
        end
        if valid_integer(fm_fs.error_count, 0, TARFS_MAX_IMPORT_LINES) is no then
            give back no
        end
        if fm_fs.error_count is not length(fm_fs.errors) then
            give back no
        end
        if length(fm_fs.errors) is not length(fm_fs.import_errors) then
            give back no
        end
        set fm_i to 0
        while fm_i < length(fm_fs.import_errors)
            set fm_ie to fm_fs.import_errors[fm_i]
            set fm_ee to fm_fs.errors[fm_i]
            if fm_ie.line is not fm_ee.line or fm_ie.name is not fm_ee.name or fm_ie.reason is not fm_ee.reason then
                give back no
            end
            set fm_i to fm_i + 1
        end
        give back yes
    end
    to fs_valid_depth_mode(v140_fs, v140_depth, v140_check_acct, v140_fast)
        if valid_integer(v140_depth, 0, 8) is no then
            give back no
        end
        set v140_root_all to v140_fs
        set v140_stack to [{fs: v140_fs, depth: v140_depth}]
        set v140_nodes to 0
        set v140_frames to []
        set v140_seen_ids to []
        set v140_all_fds to []
        set v140_ext_bytes to 0
        set v140_ext_blocks to 0
        while length(v140_stack) > 0
            set v140_nodes to v140_nodes + 1
            if v140_nodes > 512 then
                give back no
            end
            set v140_last to length(v140_stack) - 1
            set v140_frame to v140_stack[v140_last]
            set v140_stack to take(v140_stack, v140_last)
            set v140_cur to v140_frame.fs
            set v140_d to v140_frame.depth
            if valid_integer(v140_d, 0, 8) is no then
                give back no
            end
            if is_record(v140_cur) is no then
                give back no
            end
            if is_text(v140_cur.kind) is no then
                give back no
            end
            if v140_cur.kind is not "vfs" and v140_cur.kind is not "ramfs" and v140_cur.kind is not "tmpfs" and v140_cur.kind is not "devfs" and v140_cur.kind is not "tarfs" then
                give back no
            end
            if is_text(v140_cur.name) is no then
                give back no
            end
            if fs_meta_valid(v140_cur) is no then
                give back no
            end
            if valid_integer(v140_cur.next_inode, 1, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(v140_cur.max_bytes, 1, TMPFS_MAX_BYTES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.bytes_used, 0, TMPFS_MAX_BYTES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.bytes_peak, 0, TMPFS_MAX_BYTES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.max_inodes, 1, TMPFS_MAX_INODES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.inodes_used, 1, TMPFS_MAX_INODES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.fs_id, 1, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(v140_cur.caller_id, 0, MAX_BYTES) is no then
                give back no
            end
            if flag_ok(v140_cur.external_ref_ok) is no then
                give back no
            end
            if is_list(v140_cur.external_refs) is no then
                give back no
            end
            if length(v140_cur.external_refs) > TMPFS_MAX_INODES_LIMIT or length(v140_cur.external_refs) > v140_cur.max_inodes then
                give back no
            end
            if v140_cur.bytes_used > v140_cur.max_bytes or v140_cur.bytes_peak < v140_cur.bytes_used or v140_cur.bytes_peak > v140_cur.max_bytes then
                give back no
            end
            if v140_cur.inodes_used > v140_cur.max_inodes or v140_cur.inodes_used < 1 then
                give back no
            end
            if contains(v140_seen_ids, v140_cur.fs_id) is yes then
                give back no
            end
            set v140_seen_ids to push(v140_seen_ids, v140_cur.fs_id)
            if v140_ext_bytes > TMPFS_VALIDATE_MAX_EXTENT_BYTES or v140_ext_blocks > TMPFS_VALIDATE_MAX_BLOCKS then
                give back no
            end
            if v140_fast is yes then
                set v140_tree to inode_check_tree_fast_budget(v140_cur.root, 0, yes, TMPFS_VALIDATE_MAX_EXTENT_BYTES - v140_ext_bytes, TMPFS_VALIDATE_MAX_BLOCKS - v140_ext_blocks)
            else
                set v140_tree to inode_check_tree_budget(v140_cur.root, 0, yes, TMPFS_VALIDATE_MAX_EXTENT_BYTES - v140_ext_bytes, TMPFS_VALIDATE_MAX_BLOCKS - v140_ext_blocks)
            end
            if v140_tree.ok is no then
                give back no
            end
            set v140_ext_bytes to v140_ext_bytes + v140_tree.ext_bytes
            set v140_ext_blocks to v140_ext_blocks + v140_tree.ext_blocks
            if v140_cur.root.kind is not "dir" then
                give back no
            end
            for each v140_id in v140_tree.ids
                if v140_id >= v140_cur.next_inode then
                    give back no
                end
            end
            if is_list(v140_cur.mounts) is no then
                give back no
            end
            if length(v140_cur.mounts) > 64 then
                give back no
            end
            set v140_seen_paths to []
            for each v140_m in v140_cur.mounts
                if is_record(v140_m) is no then
                    give back no
                end
                if is_text(v140_m.path) is no then
                    give back no
                end
                set v140_mp to path_prepare(v140_m.path)
                if v140_mp.ok is no or v140_mp.path is not v140_m.path or v140_m.path is "/" then
                    give back no
                end
                if contains(v140_seen_paths, v140_m.path) is yes then
                    give back no
                end
                for each v140_prev_path in v140_seen_paths
                    if starts_with(v140_m.path, v140_prev_path + "/") is yes or starts_with(v140_prev_path, v140_m.path + "/") is yes then
                        give back no
                    end
                end
                set v140_seen_paths to push(v140_seen_paths, v140_m.path)
                if is_record(v140_m.fs) is no then
                    give back no
                end
                set v140_mk to tree_lookup_unchecked(v140_cur, v140_m.path)
                if v140_mk.ok is no then
                    give back no
                end
                if v140_mk.inode.kind is not "dir" then
                    give back no
                end
                set v140_stack to push(v140_stack, {fs: v140_m.fs, depth: v140_d + 1})
            end
            if is_list(v140_cur.detached) is yes then
                if length(v140_cur.detached) > 64 then
                    give back no
                end
                for each v140_det in v140_cur.detached
                    if is_record(v140_det) is no then
                        give back no
                    end
                    set v140_stack to push(v140_stack, {fs: v140_det, depth: v140_d + 1})
                end
            else if v140_cur.detached is not nothing then
                give back no
            end
            if valid_fd_table_full(v140_cur.fds) is no then
                give back no
            end
            for each v140_slot in v140_cur.fds.slots
                if v140_slot is not nothing then
                    if is_record(v140_slot) is yes then
                        if v140_slot.open is yes and v140_slot.inode is not nothing then
                            if v140_slot.mounted is yes then
                                set v140_mfs to find_mount_fs_by_path(v140_cur, v140_slot.mount_path)
                                if v140_mfs is nothing then
                                    give back no
                                end
                                if v140_mfs.fs_id is not v140_slot.fs_id then
                                    set v140_samefs to fs_find_by_id_in_tree(v140_root_all, v140_slot.fs_id)
                                    if v140_samefs is nothing then
                                        give back no
                                    end
                                    set v140_mlk2 to tree_lookup_unchecked(v140_samefs, v140_slot.rel_path)
                                    if v140_mlk2.ok is yes then
                                        if v140_check_acct is yes and inode_equiv(v140_mlk2.inode, v140_slot.inode) is no then
                                            give back no
                                        end
                                    else if tree_contains_id(v140_samefs.root, v140_slot.inode.id) is yes then
                                        give back no
                                    end
                                else
                                    set v140_mlk to tree_lookup_unchecked(v140_mfs, v140_slot.rel_path)
                                    if v140_mlk.ok is yes then
                                        if v140_check_acct is yes and inode_equiv(v140_mlk.inode, v140_slot.inode) is no then
                                            give back no
                                        end
                                    else if tree_contains_id(v140_mfs.root, v140_slot.inode.id) is yes then
                                        give back no
                                    end
                                end
                            else
                                if v140_slot.fs_id is not v140_cur.fs_id then
                                    give back no
                                end
                                set v140_ulk to tree_lookup_unchecked(v140_cur, v140_slot.path)
                                if v140_ulk.ok is yes then
                                    if v140_check_acct is yes and inode_equiv(v140_ulk.inode, v140_slot.inode) is no then
                                        give back no
                                    end
                                else if tree_contains_id(v140_cur.root, v140_slot.inode.id) is yes then
                                    give back no
                                end
                            end
                            set v140_all_fds to push(v140_all_fds, {fs_id: v140_slot.fs_id, id: v140_slot.inode.id, size: inode_storage_bytes(v140_slot.inode), inode: v140_slot.inode})
                        end
                    end
                end
            end
            if valid_integer(v140_cur.next_fd, 0, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(v140_cur.stat_opens, 0, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(v140_cur.stat_reads, 0, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(v140_cur.stat_writes, 0, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(v140_cur.stat_closes, 0, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(v140_cur.max_bytes, 1, TMPFS_MAX_BYTES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.bytes_used, 0, TMPFS_MAX_BYTES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.bytes_peak, 0, TMPFS_MAX_BYTES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.max_inodes, 1, TMPFS_MAX_INODES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.inodes_used, 1, TMPFS_MAX_INODES_LIMIT) is no then
                give back no
            end
            if valid_integer(v140_cur.fs_id, 1, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(v140_cur.caller_id, 0, MAX_BYTES) is no then
                give back no
            end
            if flag_ok(v140_cur.external_ref_ok) is no then
                give back no
            end
            if is_list(v140_cur.external_refs) is no then
                give back no
            end
            if length(v140_cur.external_refs) > TMPFS_MAX_INODES_LIMIT or length(v140_cur.external_refs) > v140_cur.max_inodes then
                give back no
            end
            set v140_erefs to external_refs_clone(v140_cur.external_refs)
            if v140_erefs is nothing then
                give back no
            end
            for each v140_er in v140_erefs
                if sorted_contains_num(v140_tree.ids, v140_er.id) is yes then
                    give back no
                end
            end
            if v140_cur.external_ref_ok is yes then
                if length(v140_erefs) is 0 then
                    give back no
                end
            else
                if length(v140_erefs) is not 0 then
                    give back no
                end
            end
            if v140_cur.bytes_used > v140_cur.max_bytes then
                give back no
            end
            if v140_cur.bytes_peak < v140_cur.bytes_used then
                give back no
            end
            if v140_cur.bytes_peak > v140_cur.max_bytes then
                give back no
            end
            if v140_cur.inodes_used > v140_cur.max_inodes then
                give back no
            end
            if v140_cur.inodes_used < 1 then
                give back no
            end
            set v140_frames to push(v140_frames, {fs: v140_cur, ids: v140_tree.ids, bytes: v140_tree.bytes, depth: v140_d})
        end
        for each v140_fr in v140_frames
            set v140_cur to v140_fr.fs
            set v140_sorted_ids to v140_fr.ids
            set v140_combined_refs to []
            for each v140_fd in v140_all_fds
                if v140_fd.fs_id is v140_cur.fs_id then
                    if sorted_contains_num(v140_sorted_ids, v140_fd.id) is no then
                        set v140_seen_ref to no
                        for each v140_cr in v140_combined_refs
                            if v140_cr.id is v140_fd.id then
                                set v140_seen_ref to yes
                                if v140_cr.inode is nothing then
                                    if v140_cr.size is not v140_fd.size then
                                        give back no
                                    end
                                else
                                    if v140_cr.size is not v140_fd.size then
                                        give back no
                                    end
                                    if inode_equiv(v140_cr.inode, v140_fd.inode) is no then
                                        give back no
                                    end
                                end
                            end
                        end
                        if v140_seen_ref is no then
                            set v140_combined_refs to push(v140_combined_refs, {id: v140_fd.id, size: v140_fd.size, inode: v140_fd.inode})
                        end
                    end
                end
            end
            for each v140_er in v140_cur.external_refs
                if sorted_contains_num(v140_sorted_ids, v140_er.id) is no then
                    set v140_seen_ref to no
                    for each v140_cr in v140_combined_refs
                        if v140_cr.id is v140_er.id then
                            set v140_seen_ref to yes
                            if v140_cr.size is not v140_er.size then
                                give back no
                            end
                        end
                    end
                    if v140_seen_ref is no then
                        set v140_combined_refs to push(v140_combined_refs, {id: v140_er.id, size: v140_er.size, inode: nothing})
                    end
                end
            end
            set v140_detached_bytes to 0
            for each v140_cr in v140_combined_refs
                set v140_detached_bytes to v140_detached_bytes + v140_cr.size
            end
            if v140_check_acct is yes then
                if v140_cur.inodes_used is not length(v140_sorted_ids) + length(v140_combined_refs) then
                    give back no
                end
                if v140_cur.bytes_used is not v140_fr.bytes + v140_detached_bytes then
                    give back no
                end
            end
        end
        give back yes
    end
    to fs_valid_depth_impl(v140_fs, v140_depth, v140_check_acct)
        give back fs_valid_depth_mode(v140_fs, v140_depth, v140_check_acct, no)
    end
    to fs_valid_depth(v140_fs, v140_depth)
        give back fs_valid_depth_impl(v140_fs, v140_depth, yes)
    end
    to fs_valid_shape(v170_fs)
        give back fs_valid_depth_impl(v170_fs, 0, no)
    end
    to fs_valid_fast(v169f_fs)
        give back fs_valid_depth_mode(v169f_fs, 0, yes, yes)
    end
    to fs_valid(v169_fs)
        give back fs_valid_depth(v169_fs, 0)
    end

    to mount_clone_depth(v127_mount, v127_depth)
        if is_record(v127_mount) is no or is_whole_number(v127_depth) is no then
            give back nothing
        end
        if is_text(v127_mount.path) is no then
            give back nothing
        end
        set v127_pp to path_prepare(v127_mount.path)
        if v127_pp.ok is no or v127_pp.path is not v127_mount.path or v127_mount.path is "/" then
            give back nothing
        end
        if v127_depth < 0 or v127_depth > MAX_COPY_DEPTH then
            give back nothing
        end
        if fs_valid(v127_mount.fs) is no then
            give back nothing
        end
        set v127_cloned_fs to fs_clone_depth(v127_mount.fs, v127_depth + 1, MAX_COPY_FS)
        if v127_cloned_fs is nothing then
            give back nothing
        end
        give back {path: v127_mount.path, fs: v127_cloned_fs}
    end

    to fs_clone_raw(v034_fs)
        give back fs_clone_depth(v034_fs, 0, MAX_COPY_FS)
    end

    to fs_clone(v034_fs)
        if fs_valid(v034_fs) is no then
            give back nothing
        end
        give back fs_clone_raw(v034_fs)
    end

    to fs_root(v035_fs)
        if is_record(v035_fs) is no then
            give back nothing
        end
        if is_record(v035_fs.root) is no then
            give back nothing
        end
        if fs_valid(v035_fs) is no then
            give back nothing
        end
        give back v035_fs.root
    end

    to fs_echo_error()
        give back {
            kind: "invalid",
            name: "invalid",
            next_inode: 0,
            root: {id: 0, kind: "dir", name: "/", mode: 0, size: 0, data: "", blocks: [], children: [], target: "", dev_expose: no, owner_id: 0},
            mounts: [],
            detached: [],
            fds: {limit: 0, slots: [], open_count: 0},
            next_fd: 0,
            stat_opens: 0,
            stat_reads: 0,
            stat_writes: 0,
            stat_closes: 0,
            max_bytes: 0,
            bytes_used: 0,
            bytes_peak: 0,
            max_inodes: 0,
            inodes_used: 0,
            external_ref_ok: no,
            external_refs: [],
            fs_id: 0,
            caller_id: 0,
            ok: no,
            reason: "bad_fs",
            import_ok: no,
            import_errors: [],
            import_error_count: 0,
            errors: [],
            error_count: 0
        }
    end

    to fs_echo_raw(v133_fs)
        if is_record(v133_fs) is yes then
            if fs_valid(v133_fs) is no then
                give back fs_echo_error()
            end
            set v133_clone to fs_clone_raw(v133_fs)
            if v133_clone is not nothing then
                give back v133_clone
            end
            give back fs_echo_error()
        end
        give back v133_fs
    end

    to fs_echo_new(v133n_fs)
        if is_record(v133n_fs) is yes then
            set v133n_clone to fs_clone_raw(v133n_fs)
            if v133n_clone is not nothing then
                give back v133n_clone
            end
            give back fs_echo_error()
        end
        give back v133n_fs
    end

    to fs_echo(v133_fs)
        give back fs_echo_raw(v133_fs)
    end
    to vfs_bump_inode(v036_fs)
        if fs_valid(v036_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v036_fs), id: 0, reason: "bad_fs"}
        end
        if valid_integer(v036_fs.next_inode, 1, MAX_BYTES - 2) is no then
            give back {ok: no, fs: fs_echo_raw(v036_fs), id: 0, reason: "bad_fs"}
        end
        set v036_newfs to fs_clone_raw(v036_fs)
        if v036_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v036_fs), id: 0, reason: "bad_fs"}
        end
        set v036_id to v036_newfs.next_inode
        if valid_integer(v036_id, 1, MAX_BYTES - 2) is no then
            give back {ok: no, fs: fs_echo_raw(v036_fs), id: 0, reason: "bad_fs"}
        end
        set v036_newfs.next_inode to v036_id + 1
        if fs_valid(v036_newfs) is no then
            give back {ok: no, fs: fs_echo_raw(v036_fs), id: 0, reason: "bad_fs"}
        end
        give back {ok: yes, fs: fs_echo_new(v036_newfs), id: v036_id, reason: "ok"}
    end










    to walk_to(v037_root, v037_path, v037_caller)
        set v037_prep to path_prepare(v037_path)
        if v037_prep.ok is no then
            give back {ok: no, inode: nothing, parent: nothing, name: "", reason: v037_prep.reason}
        end
        set v037_norm to v037_prep.path
        if is_record(v037_root) is no or is_text(v037_root.kind) is no or is_list(v037_root.children) is no then
            give back {ok: no, inode: nothing, parent: nothing, name: "", reason: "bad_fs"}
        end
        if v037_root.kind is not "dir" then
            give back {ok: no, inode: nothing, parent: nothing, name: "", reason: "bad_fs"}
        end
        if v037_norm is "/" then
            give back {ok: yes, inode: v037_root, parent: nothing, name: "/", reason: "ok"}
        end
        set v037_parts to path_parts(v037_norm)
        set v037_cur to v037_root
        set v037_parent to nothing
        set v037_i to 0
        set v037_last to length(v037_parts) - 1
        while v037_i <= v037_last
            set v037_name to v037_parts[v037_i]
            if is_record(v037_cur) is no or is_text(v037_cur.kind) is no or is_list(v037_cur.children) is no then
                give back {ok: no, inode: nothing, parent: v037_parent, name: v037_name, reason: "bad_fs"}
            end
            if v037_cur.kind is not "dir" then
                give back {ok: no, inode: nothing, parent: v037_parent, name: v037_name, reason: "not_dir"}
            end
            if inode_executable_by(v037_cur, v037_caller) is no then
                give back {ok: no, inode: nothing, parent: v037_parent, name: v037_name, reason: "not_searchable"}
            end
            set v037_idx to dir_child_index(v037_cur, v037_name)
            if v037_idx < 0 then
                give back {ok: no, inode: nothing, parent: v037_cur, name: v037_name, reason: "not_found"}
            end
            set v037_child to v037_cur.children[v037_idx]
            if is_record(v037_child) is no or is_text(v037_child.kind) is no then
                give back {ok: no, inode: nothing, parent: v037_cur, name: v037_name, reason: "bad_fs"}
            end
            set v037_parent to v037_cur
            set v037_cur to v037_child
            set v037_i to v037_i + 1
        end
        if is_record(v037_cur) is no or is_text(v037_cur.kind) is no then
            give back {ok: no, inode: nothing, parent: v037_parent, name: path_basename(v037_norm), reason: "bad_fs"}
        end
        give back {ok: yes, inode: v037_cur, parent: v037_parent, name: path_basename(v037_norm), reason: "ok"}
    end



    to vfs_collect_open_fs_ids(vc_vfs)
        set vc_bad to {ok: no, ids: []}
        if is_record(vc_vfs) is no then
            give back vc_bad
        end
        set vc_stack to [{fs: vc_vfs, depth: 0}]
        set vc_seen to []
        set vc_ids to []
        set vc_nodes to 0
        while length(vc_stack) > 0
            if vc_nodes >= 512 then
                give back vc_bad
            end
            set vc_last to length(vc_stack) - 1
            set vc_frame to vc_stack[vc_last]
            set vc_stack to take(vc_stack, vc_last)
            set vc_cur to vc_frame.fs
            set vc_d to vc_frame.depth
            if valid_integer(vc_d, 0, 8) is no or is_record(vc_cur) is no then
                give back vc_bad
            end
            set vc_nodes to vc_nodes + 1
            if valid_integer(vc_cur.fs_id, 1, MAX_BYTES) is no then
                give back vc_bad
            end
            if contains(vc_seen, vc_cur.fs_id) is yes then
                give back vc_bad
            end
            set vc_seen to push(vc_seen, vc_cur.fs_id)
            if valid_fd_table_full(vc_cur.fds) is no then
                give back vc_bad
            end
            for each vc_slot in vc_cur.fds.slots
                if vc_slot is not nothing then
                    if vc_slot.open is yes then
                        if contains(vc_ids, vc_slot.fs_id) is no then
                            set vc_ids to push(vc_ids, vc_slot.fs_id)
                        end
                    end
                end
            end
            if is_list(vc_cur.mounts) is no then
                give back vc_bad
            end
            if length(vc_cur.mounts) > 64 then
                give back vc_bad
            end
            for each vc_m in vc_cur.mounts
                if is_record(vc_m) is no then
                    give back vc_bad
                end
                if is_record(vc_m.fs) is no then
                    give back vc_bad
                end
                if mount_path_valid(vc_m.path) is no then
                    give back vc_bad
                end
                set vc_stack to push(vc_stack, {fs: vc_m.fs, depth: vc_d + 1})
            end
            if is_list(vc_cur.detached) is yes then
                if length(vc_cur.detached) > 64 then
                    give back vc_bad
                end
                for each vc_det in vc_cur.detached
                    if is_record(vc_det) is no then
                        give back vc_bad
                    end
                    set vc_stack to push(vc_stack, {fs: vc_det, depth: vc_d + 1})
                end
            else if vc_cur.detached is not nothing then
                give back vc_bad
            end
        end
        give back {ok: yes, ids: vc_ids}
    end

    to vfs_fd_references_fs_id(vr_vfs, vr_fs_id)
        if is_record(vr_vfs) is no or is_whole_number(vr_fs_id) is no then
            give back no
        end
        set vr_refs to vfs_collect_open_fs_ids(vr_vfs)
        if vr_refs.ok is no then
            give back yes
        end
        if contains(vr_refs.ids, vr_fs_id) is yes then
            give back yes
        end
        give back no
    end

    to vfs_find_detached_by_id(vd_vfs, vd_fs_id)
        if is_record(vd_vfs) is no or is_whole_number(vd_fs_id) is no then
            give back nothing
        end
        if is_list(vd_vfs.detached) is no then
            give back nothing
        end
        if length(vd_vfs.detached) > 64 then
            give back nothing
        end
        for each vd_det in vd_vfs.detached
            if is_record(vd_det) is no then
                give back nothing
            end
            if vd_det.fs_id is vd_fs_id then
                give back vd_det
            end
        end
        give back nothing
    end

    to detached_root_ids_match(dr_a, dr_b)
        if is_record(dr_a) is no or is_record(dr_b) is no then
            give back no
        end
        set dr_ta to inode_check_tree_budget(dr_a, 0, yes, TMPFS_VALIDATE_MAX_EXTENT_BYTES, TMPFS_VALIDATE_MAX_BLOCKS)
        if dr_ta.ok is no then
            give back no
        end
        set dr_tb to inode_check_tree_budget(dr_b, 0, yes, TMPFS_VALIDATE_MAX_EXTENT_BYTES, TMPFS_VALIDATE_MAX_BLOCKS)
        if dr_tb.ok is no then
            give back no
        end
        if length(dr_ta.ids) is not length(dr_tb.ids) then
            give back no
        end
        set dr_i to 0
        while dr_i < length(dr_ta.ids)
            if dr_ta.ids[dr_i] is not dr_tb.ids[dr_i] then
                give back no
            end
            set dr_i to dr_i + 1
        end
        give back yes
    end

    to vfs_collect_open_refs_for_fs(vor_vfs, vor_fs_id)
        if is_record(vor_vfs) is no or valid_integer(vor_fs_id, 1, MAX_BYTES) is no then
            give back {ok: no, refs: []}
        end
        set vor_stack to [{fs: vor_vfs, depth: 0}]
        set vor_seen to []
        set vor_refs to []
        set vor_nodes to 0
        while length(vor_stack) > 0
            if vor_nodes >= 512 then
                give back {ok: no, refs: []}
            end
            set vor_last to length(vor_stack) - 1
            set vor_frame to vor_stack[vor_last]
            set vor_stack to take(vor_stack, vor_last)
            set vor_cur to vor_frame.fs
            set vor_d to vor_frame.depth
            if vor_d < 0 or vor_d > 8 or is_record(vor_cur) is no then
                give back {ok: no, refs: []}
            end
            set vor_nodes to vor_nodes + 1
            if valid_integer(vor_cur.fs_id, 1, MAX_BYTES) is no then
                give back {ok: no, refs: []}
            end
            if contains(vor_seen, vor_cur.fs_id) is yes then
                give back {ok: no, refs: []}
            end
            set vor_seen to push(vor_seen, vor_cur.fs_id)
            if valid_fd_table_full(vor_cur.fds) is no then
                give back {ok: no, refs: []}
            end
            for each vor_slot in vor_cur.fds.slots
                if vor_slot is not nothing then
                    if is_record(vor_slot) is yes and vor_slot.open is yes and vor_slot.inode is not nothing then
                        if is_record(vor_slot.inode) is yes and vor_slot.fs_id is vor_fs_id then
                            set vor_refs to push(vor_refs, {id: vor_slot.inode.id, size: inode_storage_bytes(vor_slot.inode)})
                        end
                    end
                end
            end
            if is_list(vor_cur.mounts) is no or length(vor_cur.mounts) > 64 then
                give back {ok: no, refs: []}
            end
            for each vor_m in vor_cur.mounts
                if is_record(vor_m) is no or is_record(vor_m.fs) is no then
                    give back {ok: no, refs: []}
                end
                set vor_stack to push(vor_stack, {fs: vor_m.fs, depth: vor_d + 1})
            end
            if is_list(vor_cur.detached) is yes then
                if length(vor_cur.detached) > 64 then
                    give back {ok: no, refs: []}
                end
                for each vor_det in vor_cur.detached
                    if is_record(vor_det) is no then
                        give back {ok: no, refs: []}
                    end
                    set vor_stack to push(vor_stack, {fs: vor_det, depth: vor_d + 1})
                end
            else if vor_cur.detached is not nothing then
                give back {ok: no, refs: []}
            end
        end
        give back {ok: yes, refs: vor_refs}
    end

    to open_ref_has_id(orh_refs, orh_id)
        if is_list(orh_refs) is no then
            give back no
        end
        if valid_integer(orh_id, 1, MAX_BYTES) is no then
            give back no
        end
        for each orh_ref in orh_refs
            if is_record(orh_ref) is no then
                give back no
            end
            if valid_integer(orh_ref.id, 1, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(orh_ref.size, 0, MAX_FILE_BYTES) is no then
                give back no
            end
        end
        for each orh_ref in orh_refs
            if orh_ref.id is orh_id then
                give back yes
            end
        end
        give back no
    end

    to open_ref_has_id_size(orh_refs, orh_id, orh_size)
        if is_list(orh_refs) is no then
            give back no
        end
        if valid_integer(orh_id, 1, MAX_BYTES) is no then
            give back no
        end
        if valid_integer(orh_size, 0, MAX_FILE_BYTES) is no then
            give back no
        end
        for each orh_ref in orh_refs
            if is_record(orh_ref) is no then
                give back no
            end
            if valid_integer(orh_ref.id, 1, MAX_BYTES) is no then
                give back no
            end
            if valid_integer(orh_ref.size, 0, MAX_FILE_BYTES) is no then
                give back no
            end
        end
        for each orh_ref in orh_refs
            if orh_ref.id is orh_id and orh_ref.size is orh_size then
                give back yes
            end
        end
        give back no
    end

    to detached_update_lineage_ok(dl_vfs, dl_old, dl_new, dl_fs_id)
        if is_record(dl_old) is no or is_record(dl_new) is no then
            give back no
        end
        if fs_valid(dl_old) is no or fs_valid(dl_new) is no then
            give back no
        end
        if dl_old.fs_id is not dl_fs_id or dl_new.fs_id is not dl_fs_id then
            give back no
        end
        if dl_old.kind is not dl_new.kind or dl_old.name is not dl_new.name then
            give back no
        end
        if dl_old.caller_id is not dl_new.caller_id then
            give back no
        end
        if dl_old.max_bytes is not dl_new.max_bytes or dl_old.max_inodes is not dl_new.max_inodes then
            give back no
        end
        if dl_old.next_inode is not dl_new.next_inode then
            give back no
        end
        if dl_new.bytes_peak < dl_old.bytes_peak then
            give back no
        end
        if detached_root_ids_match(dl_old.root, dl_new.root) is no then
            give back no
        end
        set dl_old_refs to external_refs_clone(dl_old.external_refs)
        set dl_new_refs to external_refs_clone(dl_new.external_refs)
        if dl_old_refs is nothing or dl_new_refs is nothing then
            give back no
        end
        set dl_open to vfs_collect_open_refs_for_fs(dl_vfs, dl_fs_id)
        if dl_open.ok is no then
            give back no
        end
        for each dl_nr in dl_new_refs
            set dl_old_match to nothing
            for each dl_or in dl_old_refs
                if dl_or.id is dl_nr.id then
                    set dl_old_match to dl_or
                end
            end
            if dl_old_match is nothing then
                give back no
            end
            if dl_nr.size is not dl_old_match.size then
                if open_ref_has_id_size(dl_open.refs, dl_nr.id, dl_nr.size) is no then
                    give back no
                end
            end
        end
        for each dl_or2 in dl_old_refs
            set dl_kept to no
            for each dl_nr2 in dl_new_refs
                if dl_nr2.id is dl_or2.id then
                    set dl_kept to yes
                end
            end
            if dl_kept is no then
                if open_ref_has_id(dl_open.refs, dl_or2.id) is yes then
                    give back no
                end
            end
        end
        give back yes
    end

    to vfs_update_detached_fs(vu_vfs, vu_fs_id, vu_newfs)
        if is_record(vu_vfs) is no then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        if is_list(vu_vfs.detached) is no then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        if is_record(vu_newfs) is no then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        if valid_integer(vu_fs_id, 1, MAX_BYTES) is no then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        if length(vu_vfs.detached) > 64 then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        if fs_valid(vu_newfs) is no then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        if vu_newfs.fs_id is not vu_fs_id then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        set vu_new_clone to fs_clone_raw(vu_newfs)
        if vu_new_clone is nothing then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        set vu_match to 0
        set vu_malformed to no
        set vu_old to nothing
        for each vu_det in vu_vfs.detached
            if is_record(vu_det) is no then
                set vu_malformed to yes
            else if valid_integer(vu_det.fs_id, 1, MAX_BYTES) is no then
                set vu_malformed to yes
            else if vu_det.fs_id is vu_fs_id then
                set vu_match to vu_match + 1
                set vu_old to vu_det
            end
        end
        if vu_malformed is yes then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        if vu_match is 0 then
            give back {ok: no, fs: vu_vfs, reason: "not_found"}
        end
        if vu_match > 1 then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        if vu_old is nothing then
            give back {ok: no, fs: vu_vfs, reason: "not_found"}
        end
        if detached_update_lineage_ok(vu_vfs, vu_old, vu_newfs, vu_fs_id) is no then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        set vu_out to fs_clone_raw(vu_vfs)
        if vu_out is nothing then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        set vu_cloned_dets to vu_out.detached
        if is_list(vu_cloned_dets) is no or length(vu_cloned_dets) is not length(vu_vfs.detached) then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        set vu_list to []
        set vu_i to 0
        while vu_i < length(vu_vfs.detached)
            set vu_src to vu_vfs.detached[vu_i]
            if vu_src.fs_id is vu_fs_id then
                set vu_list to push(vu_list, vu_new_clone)
            else
                set vu_keep to vu_cloned_dets[vu_i]
                if vu_keep is nothing then
                    give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
                end
                set vu_list to push(vu_list, vu_keep)
            end
            set vu_i to vu_i + 1
        end
        if length(vu_list) > 64 then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        for each vu_entry in vu_list
            if is_record(vu_entry) is no then
                give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
            end
            if fs_valid(vu_entry) is no then
                give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
            end
        end
        set vu_out.detached to vu_list
        if fs_valid(vu_out) is no then
            give back {ok: no, fs: vu_vfs, reason: "bad_fs"}
        end
        give back {ok: yes, fs: vu_out, reason: "ok"}
    end

    to vfs_prune_detached(vp_vfs)
        if is_record(vp_vfs) is no then
            give back vp_vfs
        end
        if is_list(vp_vfs.detached) is no then
            give back vp_vfs
        end
        if length(vp_vfs.detached) > 64 then
            give back vp_vfs
        end
        for each vp_det in vp_vfs.detached
            if is_record(vp_det) is no then
                give back vp_vfs
            end
            if valid_integer(vp_det.fs_id, 1, MAX_BYTES) is no then
                give back vp_vfs
            end
        end
        set vp_refs to vfs_collect_open_fs_ids(vp_vfs)
        if vp_refs.ok is no then
            give back vp_vfs
        end
        set vp_keep_idx to []
        set vp_i to 0
        while vp_i < length(vp_vfs.detached)
            if contains(vp_refs.ids, vp_vfs.detached[vp_i].fs_id) is yes then
                set vp_keep_idx to push(vp_keep_idx, vp_i)
            end
            set vp_i to vp_i + 1
        end
        if length(vp_keep_idx) is length(vp_vfs.detached) then
            give back vp_vfs
        end
        set vp_out to fs_clone_raw(vp_vfs)
        if vp_out is nothing then
            give back vp_vfs
        end
        set vp_cloned_dets to vp_out.detached
        if is_list(vp_cloned_dets) is no or length(vp_cloned_dets) is not length(vp_vfs.detached) then
            give back vp_vfs
        end
        set vp_list to []
        for each vp_idx in vp_keep_idx
            set vp_keep to vp_cloned_dets[vp_idx]
            if is_record(vp_keep) is no then
                give back vp_vfs
            end
            set vp_list to push(vp_list, vp_keep)
        end
        set vp_out.detached to vp_list
        if fs_valid(vp_out) is no then
            give back vp_vfs
        end
        give back vp_out
    end

    to valid_mount_depth(v139_mount, v139_depth)
        if valid_integer(v139_depth, 0, 8) is no then
            give back no
        end
        if is_record(v139_mount) is no then
            give back no
        end
        if is_text(v139_mount.path) is no then
            give back no
        end
        set v139_pp to path_prepare(v139_mount.path)
        if v139_pp.ok is no then
            give back no
        end
        if v139_pp.path is not v139_mount.path or v139_mount.path is "/" then
            give back no
        end
        if is_record(v139_mount.fs) is no then
            give back no
        end
        if fs_valid_depth(v139_mount.fs, v139_depth + 1) is no then
            give back no
        end
        give back yes
    end
    to inode_blocks(v141_inode)
        if is_record(v141_inode) is no then
            give back []
        end
        if is_list(v141_inode.blocks) is yes then
            give back v141_inode.blocks
        end
        set v141_out to []
        if is_text(v141_inode.data) is yes then
            if length(v141_inode.data) > 0 then
                set v141_len to utf8_byte_len_capped(v141_inode.data, MAX_BLOCK_SPLIT_BYTES)
                set v141_out to push(v141_out, {start: 0, data: v141_inode.data, len: v141_len})
            end
        end
        give back v141_out
    end

    to blocks_edit_check(v142e_blocks, v142e_at, v142e_mid_len)
        if is_list(v142e_blocks) is no then
            give back {ok: no, reason: "bad_fs"}
        end
        if is_whole_number(v142e_at) is no or is_whole_number(v142e_mid_len) is no then
            give back {ok: no, reason: "bad_offset"}
        end
        if v142e_at < 0 or v142e_mid_len < 0 then
            give back {ok: no, reason: "bad_offset"}
        end
        set v142e_end to v142e_at + v142e_mid_len
        if v142e_end > MAX_FILE_BYTES then
            give back {ok: no, reason: "no_space"}
        end
        set v142e_split_total to 0
        for each v142e_blk in v142e_blocks
            if is_record(v142e_blk) is no or is_whole_number(v142e_blk.start) is no or is_text(v142e_blk.data) is no then
                give back {ok: no, reason: "bad_fs"}
            end
            set v142e_bs to v142e_blk.start
            if v142e_bs < 0 or v142e_bs > MAX_FILE_BYTES then
                give back {ok: no, reason: "bad_fs"}
            end
            set v142e_blen to utf8_byte_len_capped(v142e_blk.data, MAX_BLOCK_SPLIT_BYTES)
            if v142e_blen < 0 then
                give back {ok: no, reason: "bad_fs"}
            end
            if v142e_blen > MAX_BLOCK_SPLIT_BYTES then
                give back {ok: no, reason: "too_large"}
            end
            set v142e_be to v142e_bs + v142e_blen
            if v142e_be < v142e_bs or v142e_be > MAX_FILE_BYTES then
                give back {ok: no, reason: "bad_fs"}
            end
            if v142e_bs < v142e_end then
                if v142e_blen <= 0 or v142e_blen > MAX_BLOCK_SPLIT_BYTES then
                    give back {ok: no, reason: "too_large"}
                end
                if v142e_be > v142e_at and v142e_bs < v142e_end then
                    if v142e_blen > MAX_BLOCK_SPLIT_BYTES then
                        give back {ok: no, reason: "too_large"}
                    end
                    if v142e_bs < v142e_at then
                        set v142e_split_total to v142e_split_total + v142e_at - v142e_bs
                    end
                    if v142e_be > v142e_end then
                        set v142e_split_total to v142e_split_total + v142e_be - v142e_end
                    end
                    if v142e_split_total > MAX_BLOCK_SPLIT_BYTES then
                        give back {ok: no, reason: "too_large"}
                    end
                end
            end
        end
        give back {ok: yes, reason: "ok"}
    end

    to blocks_write(v142_blocks, v142_at, v142_mid_bytes)
        if is_list(v142_blocks) is no or is_list(v142_mid_bytes) is no then
            give back nothing
        end
        if is_whole_number(v142_at) is no then
            give back nothing
        end
        set v142_mid_len to length(v142_mid_bytes)
        if v142_at < 0 or v142_at > MAX_FILE_BYTES or v142_mid_len < 0 or v142_mid_len > MAX_MATERIALIZE_BYTES then
            give back nothing
        end
        set v142_end to v142_at + v142_mid_len
        if v142_end > MAX_FILE_BYTES then
            give back nothing
        end
        if utf8_bytes_valid_any_chunked(v142_mid_bytes) is no then
            give back nothing
        end
        set v142_meas to blocks_measure(v142_blocks, MAX_FILE_BYTES, TMPFS_VALIDATE_MAX_EXTENT_BYTES, MAX_FILE_EXTENTS)
        if v142_meas.ok is no then
            give back nothing
        end
        set v142_parts to []
        set v142_out_bytes to 0
        set v142_bi to 0
        while v142_bi < length(v142_blocks)
            set v142_blk to v142_blocks[v142_bi]
            set v142_bs to v142_blk.start
            set v142_btext to v142_blk.data
            set v142_blen to v142_meas.lens[v142_bi]
            set v142_be to v142_bs + v142_blen
            if v142_be <= v142_at or v142_bs >= v142_end then
                if v142_blen > 0 then
                    set v142_parts to push(v142_parts, {start: v142_bs, data: v142_btext, len: v142_blen})
                    set v142_out_bytes to v142_out_bytes + v142_blen
                end
            else
                set v142_bb to bytes_from_text(v142_btext)
                if length(v142_bb) > MAX_BLOCK_SPLIT_BYTES then
                    give back nothing
                end
                if v142_bs < v142_at then
                    set v142_left_n to v142_at - v142_bs
                    set v142_left_res to byte_slice_chunked_checked(v142_bb, 0, v142_left_n)
                    if v142_left_res.ok is no then
                        give back nothing
                    end
                    set v142_left to v142_left_res.data
                    if length(v142_left) is not v142_left_n or path_cont_byte(v142_bb[v142_left_n]) is yes then
                        give back nothing
                    end
                    set v142_parts to push(v142_parts, {start: v142_bs, data: bytes_text(v142_left), len: v142_left_n})
                    set v142_out_bytes to v142_out_bytes + v142_left_n
                    if v142_out_bytes > TMPFS_VALIDATE_MAX_EXTENT_BYTES then
                        give back nothing
                    end
                end
                if v142_be > v142_end then
                    set v142_roff to v142_end - v142_bs
                    set v142_right_n to v142_be - v142_end
                    set v142_right_res to byte_slice_chunked_checked(v142_bb, v142_roff, v142_right_n)
                    if v142_right_res.ok is no then
                        give back nothing
                    end
                    set v142_right to v142_right_res.data
                    if length(v142_right) is not v142_right_n or path_cont_byte(v142_bb[v142_roff]) is yes then
                        give back nothing
                    end
                    set v142_parts to push(v142_parts, {start: v142_end, data: bytes_text(v142_right), len: v142_right_n})
                    set v142_out_bytes to v142_out_bytes + v142_right_n
                    if v142_out_bytes > TMPFS_VALIDATE_MAX_EXTENT_BYTES then
                        give back nothing
                    end
                end
            end
            if v142_out_bytes > TMPFS_VALIDATE_MAX_EXTENT_BYTES or length(v142_parts) > MAX_FILE_EXTENTS then
                give back nothing
            end
            set v142_bi to v142_bi + 1
        end
        if v142_mid_len > 0 then
            if v142_out_bytes + v142_mid_len > TMPFS_VALIDATE_MAX_EXTENT_BYTES then
                give back nothing
            end
            set v142_parts to push(v142_parts, {start: v142_at, data: bytes_text(v142_mid_bytes), len: v142_mid_len})
            set v142_out_bytes to v142_out_bytes + v142_mid_len
        end
        if length(v142_parts) > MAX_FILE_EXTENTS then
            give back nothing
        end
        set v142_sorted to []
        for each v142_p in v142_parts
            set v142_pos to 0
            set v142_placed to no
            while v142_pos < length(v142_sorted) and v142_placed is no
                if v142_p.start < v142_sorted[v142_pos].start then
                    set v142_sorted to list_insert(v142_sorted, v142_pos, v142_p)
                    set v142_placed to yes
                else
                    set v142_pos to v142_pos + 1
                end
            end
            if v142_placed is no then
                set v142_sorted to push(v142_sorted, v142_p)
            end
        end
        give back v142_sorted
    end

    to blocks_read_bytes(v143_inode, v143_offset, v143_length)
        set v143_out to []
        if is_record(v143_inode) is no or is_whole_number(v143_offset) is no or is_whole_number(v143_length) is no then
            give back v143_out
        end
        if valid_integer(v143_inode.size, 0, MAX_FILE_BYTES) is no then
            give back v143_out
        end
        if v143_offset < 0 or v143_offset > MAX_FILE_BYTES or v143_length <= 0 then
            give back v143_out
        end
        if v143_length > MAX_MATERIALIZE_BYTES then
            give back v143_out
        end
        set v143_end to v143_offset + v143_length
        if v143_end > MAX_FILE_BYTES then
            give back v143_out
        end
        if is_list(v143_inode.blocks) is yes and length(v143_inode.blocks) > MAX_FILE_EXTENTS then
            give back v143_out
        end
        set v143_blocks to inode_blocks(v143_inode)
        if length(v143_blocks) > MAX_FILE_EXTENTS then
            give back v143_out
        end
        set v143_lens to []
        set v143_prev_end to 0
        set v143_ext_bytes to 0
        set v143_chk_i to 0
        while v143_chk_i < length(v143_blocks)
            set v143_chk to v143_blocks[v143_chk_i]
            if is_record(v143_chk) is no or is_whole_number(v143_chk.start) is no or is_text(v143_chk.data) is no then
                give back []
            end
            if v143_chk.start < 0 or v143_chk.start > MAX_FILE_BYTES then
                give back []
            end
            set v143_chk_len to utf8_byte_len_capped(v143_chk.data, MAX_BLOCK_SPLIT_BYTES)
            if v143_chk_len <= 0 or v143_chk_len > MAX_BLOCK_SPLIT_BYTES then
                give back []
            end
            if v143_ext_bytes + v143_chk_len > TMPFS_VALIDATE_MAX_EXTENT_BYTES then
                give back []
            end
            if v143_chk.len is not nothing then
                if is_whole_number(v143_chk.len) is no or v143_chk.len is not v143_chk_len then
                    give back []
                end
            end
            set v143_ext_bytes to v143_ext_bytes + v143_chk_len
            if v143_ext_bytes > TMPFS_VALIDATE_MAX_EXTENT_BYTES then
                give back []
            end
            if v143_chk.start < v143_prev_end then
                give back []
            end
            set v143_chk_end to v143_chk.start + v143_chk_len
            if v143_chk_end > MAX_FILE_BYTES or v143_chk_end > v143_inode.size then
                give back []
            end
            set v143_prev_end to v143_chk_end
            set v143_lens to push(v143_lens, v143_chk_len)
            set v143_chk_i to v143_chk_i + 1
        end
        set v143_pos to v143_offset
        set v143_ridx to 0
        while v143_ridx < length(v143_blocks)
            if v143_pos < v143_end then
                set v143_blk to v143_blocks[v143_ridx]
                set v143_bs to v143_blk.start
                set v143_be to v143_bs + v143_lens[v143_ridx]
                if v143_be > v143_pos and v143_bs < v143_end then
                    set v143_bb to bytes_from_text(v143_blk.data)
                    set v143_from to v143_pos
                    if v143_bs > v143_from then
                        set v143_from to v143_bs
                    end
                    while v143_pos < v143_from
                        set v143_out to push(v143_out, 0)
                        set v143_pos to v143_pos + 1
                    end
                    set v143_to to v143_end
                    if v143_be < v143_to then
                        set v143_to to v143_be
                    end
                    set v143_k to v143_from - v143_bs
                    while v143_from < v143_to
                        set v143_b to v143_bb[v143_k]
                        if is_whole_number(v143_b) is no or v143_b < 0 or v143_b > 255 then
                            give back []
                        end
                        set v143_out to push(v143_out, v143_b)
                        set v143_from to v143_from + 1
                        set v143_k to v143_k + 1
                    end
                    set v143_pos to v143_to
                end
            end
            set v143_ridx to v143_ridx + 1
        end
        while v143_pos < v143_end
            set v143_out to push(v143_out, 0)
            set v143_pos to v143_pos + 1
        end
        give back v143_out
    end


    to fd_references_inode(v145_table, v145_fs_id, v145_inode_id)
        if is_record(v145_table) is no then
            give back no
        end
        if is_list(v145_table.slots) is no then
            give back no
        end
        for each v145_slot in v145_table.slots
            if v145_slot is not nothing then
                if is_record(v145_slot) is yes then
                    if v145_slot.open is yes then
                        if v145_slot.inode is not nothing then
                            if is_record(v145_slot.inode) is yes then
                                if v145_slot.fs_id is v145_fs_id then
                                    if v145_slot.inode.id is v145_inode_id then
                                        give back yes
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        give back no
    end

    to fd_entry_make(v058_fd, v058_path, v058_flags, v058_offset, v058_inode, v058_fs_id, v058_mount_path, v058_mounted, v058_rel_path)
        if valid_integer(v058_fd, 0, MAX_FDS - 1) is no then
            give back nothing
        end
        if is_text(v058_path) is no then
            give back nothing
        end
        set v058_pp to path_prepare(v058_path)
        if v058_pp.ok is no or v058_pp.path is not v058_path then
            give back nothing
        end
        if flags_valid(v058_flags) is no then
            give back nothing
        end
        if valid_integer(v058_offset, 0, MAX_FILE_BYTES) is no then
            give back nothing
        end
        if valid_integer(v058_fs_id, 1, MAX_BYTES) is no then
            give back nothing
        end
        if is_text(v058_mount_path) is no or is_text(v058_rel_path) is no then
            give back nothing
        end
        if flag_ok(v058_mounted) is no then
            give back nothing
        end
        if v058_mounted is yes then
            set v058_mpp to path_prepare(v058_mount_path)
            if v058_mpp.ok is no or v058_mpp.path is not v058_mount_path or v058_mount_path is "/" then
                give back nothing
            end
            set v058_rpp to path_prepare(v058_rel_path)
            if v058_rpp.ok is no or v058_rpp.path is not v058_rel_path then
                give back nothing
            end
            set v058_expected to v058_mount_path + v058_rel_path
            if v058_rel_path is "/" then
                set v058_expected to v058_mount_path
            end
            if v058_path is not v058_expected then
                give back nothing
            end
        else
            if v058_mount_path is not "" then
                give back nothing
            end
            set v058_rpp2 to path_prepare(v058_rel_path)
            if v058_rpp2.ok is no or v058_rpp2.path is not v058_rel_path or v058_rel_path is not v058_path then
                give back nothing
            end
        end
        if is_record(v058_inode) is no then
            give back nothing
        end
        set v058_inode_copy to inode_clone_subtree(v058_inode)
        if v058_inode_copy is nothing then
            give back nothing
        end
        give back {
            fd: v058_fd,
            path: v058_path,
            flags: v058_flags,
            offset: v058_offset,
            open: yes,
            inode: v058_inode_copy,
            fs_id: v058_fs_id,
            mount_path: v058_mount_path,
            mounted: v058_mounted,
            rel_path: v058_rel_path
        }
    end
    to fd_update_inode_group(v146_table, v146_fs_id, v146_inode_id, v146_new_inode)
        if is_record(v146_table) is no then
            give back nothing
        end
        if valid_integer(v146_table.limit, 1, MAX_FDS) is no then
            give back nothing
        end
        if is_list(v146_table.slots) is no then
            give back nothing
        end
        if length(v146_table.slots) is not v146_table.limit then
            give back nothing
        end
        if valid_integer(v146_fs_id, 1, MAX_BYTES) is no then
            give back nothing
        end
        if valid_integer(v146_inode_id, 0, MAX_BYTES) is no then
            give back nothing
        end
        if is_record(v146_new_inode) is no then
            give back nothing
        end
        set v146_slots to []
        for each v146_slot in v146_table.slots
            if v146_slot is not nothing then
                if is_record(v146_slot) is yes then
                    if v146_slot.open is yes then
                        if v146_slot.inode is not nothing then
                            if is_record(v146_slot.inode) is yes then
                                if v146_slot.fs_id is v146_fs_id then
                                    if v146_slot.inode.id is v146_inode_id then
                                        set v146_made to fd_entry_make(v146_slot.fd, v146_slot.path, v146_slot.flags, v146_slot.offset, v146_new_inode, v146_slot.fs_id, v146_slot.mount_path, v146_slot.mounted, v146_slot.rel_path)
                                        if v146_made is nothing then
                                            give back nothing
                                        end
                                        set v146_slots to push(v146_slots, v146_made)
                                    else
                                        set v146_slots to push(v146_slots, v146_slot)
                                    end
                                else
                                    set v146_slots to push(v146_slots, v146_slot)
                                end
                            else
                                set v146_slots to push(v146_slots, v146_slot)
                            end
                        else
                            set v146_slots to push(v146_slots, v146_slot)
                        end
                    else
                        set v146_slots to push(v146_slots, v146_slot)
                    end
                else
                    set v146_slots to push(v146_slots, v146_slot)
                end
            else
                set v146_slots to push(v146_slots, v146_slot)
            end
        end
        give back {limit: v146_table.limit, slots: v146_slots, open_count: v146_table.open_count}
    end

    to fd_entry_linked_direct(v147_fs, v147_entry)
        if is_record(v147_entry) is no then
            give back no
        end
        if v147_entry.inode is nothing then
            give back no
        end
        if v147_entry.fs_id is not v147_fs.fs_id then
            give back no
        end
        set v147_lk to tree_lookup_unchecked(v147_fs, v147_entry.path)
        if v147_lk.ok is no then
            give back no
        end
        if v147_lk.inode.id is v147_entry.inode.id then
            give back yes
        end
        give back no
    end


    to walk_lookup(v038_fs, v038_path)
        if is_record(v038_fs) is no then
            give back {ok: no, reason: "bad_fs", path: ""}
        end
        set v038_prep to path_prepare(v038_path)
        if v038_prep.ok is no then
            give back {ok: no, reason: v038_prep.reason, path: ""}
        end
        set v038_norm to v038_prep.path
        set v038_res to walk_to(v038_fs.root, v038_norm, fs_caller_id(v038_fs))
        if v038_res.ok is no then
            give back {ok: no, reason: v038_res.reason, path: v038_norm}
        end
        set v038_iclone to inode_clone_subtree(v038_res.inode)
        if v038_iclone is nothing then
            give back {ok: no, inode: nothing, reason: "bad_fs", path: v038_norm}
        end
        give back {ok: yes, inode: v038_iclone, path: v038_norm, reason: "ok"}
    end


    to lookup_access_allowed(v038a_lk, v038a_caller)
        if v038a_lk.ok is no then
            give back v038a_lk
        end
        if is_record(v038a_lk.inode) is no then
            give back {ok: no, reason: "bad_fs", path: v038a_lk.path}
        end
        if v038a_lk.inode.kind is "dir" then
            if inode_executable_by(v038a_lk.inode, v038a_caller) is no then
                give back {ok: no, reason: "not_searchable", path: v038a_lk.path}
            end
        else if inode_readable_by(v038a_lk.inode, v038a_caller) is no then
            give back {ok: no, reason: "not_readable", path: v038a_lk.path}
        end
        give back v038a_lk
    end

    to fs_lookup(v038_fs, v038_path)
        if fs_valid_fast(v038_fs) is no then
            give back {ok: no, reason: "bad_fs", path: ""}
        end
        set v038_prep to fs_path_prepare_live(v038_fs, v038_path)
        if v038_prep.ok is no then
            give back {ok: no, inode: nothing, reason: v038_prep.reason, path: ""}
        end
        set v038_lk to walk_lookup(v038_fs, v038_prep.path)
        give back lookup_access_allowed(v038_lk, fs_caller_id(v038_fs))
    end

    to replace_node_at(v039_root, v039_parts, v039_depth, v039_new_node)
        set v039_plen to length(v039_parts)
        if v039_depth >= v039_plen then
            give back {ok: yes, inode: v039_new_node, reason: "ok"}
        end
        if v039_depth < 0 then
            give back {ok: no, inode: v039_root, reason: "not_found"}
        end
        set v039_cur to v039_root
        set v039_anc to []
        set v039_i to v039_depth
        while v039_i < v039_plen - 1
            set v039_name to v039_parts[v039_i]
            set v039_idx to dir_child_index(v039_cur, v039_name)
            if v039_idx < 0 then
                give back {ok: no, inode: v039_root, reason: "not_found"}
            end
            set v039_child to v039_cur.children[v039_idx]
            if v039_child.kind is not "dir" then
                give back {ok: no, inode: v039_root, reason: "not_dir"}
            end
            set v039_anc to push(v039_anc, {node: v039_cur, idx: v039_idx})
            set v039_cur to v039_child
            set v039_i to v039_i + 1
        end
        set v039_last_name to v039_parts[v039_plen - 1]
        set v039_last_idx to dir_child_index(v039_cur, v039_last_name)
        if v039_last_idx < 0 then
            give back {ok: no, inode: v039_root, reason: "not_found"}
        end
        set v039_updated to inode_clone_subtree(v039_cur)
        if v039_updated is nothing then
            give back {ok: no, inode: v039_root, reason: "bad_fs"}
        end
        set v039_updated.children to list_set(v039_updated.children, v039_last_idx, v039_new_node)
        while length(v039_anc) > 0
            set v039_alast to length(v039_anc) - 1
            set v039_frame to v039_anc[v039_alast]
            set v039_anc to take(v039_anc, v039_alast)
            set v039_parent_clone to inode_clone_subtree(v039_frame.node)
            if v039_parent_clone is nothing then
                give back {ok: no, inode: v039_root, reason: "bad_fs"}
            end
            set v039_parent_clone.children to list_set(v039_parent_clone.children, v039_frame.idx, v039_updated)
            set v039_updated to v039_parent_clone
        end
        give back {ok: yes, inode: v039_updated, reason: "ok"}
    end

    to fs_replace_inode_raw(v040_fs, v040_path, v040_inode)
        if fs_valid(v040_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_fs"}
        end
        if valid_inode(v040_inode) is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
        end
        set v040_prep to path_prepare(v040_path)
        if v040_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: v040_prep.reason}
        end
        set v040_norm to v040_prep.path
        set v040_newfs to fs_clone_raw(v040_fs)
        if v040_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_fs"}
        end
        if v040_norm is "/" then
            if is_record(v040_inode) is no or v040_inode.kind is not "dir" or v040_inode.name is not "/" then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
            if is_record(v040_fs.root) is no or v040_inode.id is not v040_fs.root.id then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
            set v040_root_copy to inode_clone_subtree(v040_inode)
            if v040_root_copy is nothing then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
            set v040_newfs.root to v040_root_copy
            if fs_valid(v040_newfs) is no then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_fs"}
            end
            give back {ok: yes, fs: fs_echo_new(v040_newfs), reason: "ok"}
        end
        set v040_parts to path_parts(v040_norm)
        set v040_res to replace_node_at(v040_newfs.root, v040_parts, 0, v040_inode)
        if v040_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: v040_res.reason}
        end
        set v040_newfs.root to v040_res.inode
        if fs_valid_shape(v040_newfs) is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: fs_echo_new(v040_newfs), reason: "ok"}
    end

    to fs_set_inode_impl(v040i_fs, v040i_path, v040i_inode)
        give back fs_set_inode_accounted_public(v040i_fs, v040i_path, v040i_inode)
    end

    to tmpfs_apply_write(v042_fs, v042_old_len, v042_new_len)
        if valid_integer(v042_old_len, 0, MAX_FILE_BYTES) is no or valid_integer(v042_new_len, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, fs: v042_fs, reason: "bad_length"}
        end
        if valid_integer(v042_fs.bytes_used, 0, TMPFS_MAX_BYTES_LIMIT) is no or valid_integer(v042_fs.max_bytes, 1, TMPFS_MAX_BYTES_LIMIT) is no then
            give back {ok: no, fs: v042_fs, reason: "bad_fs"}
        end
        if valid_integer(v042_fs.bytes_peak, 0, TMPFS_MAX_BYTES_LIMIT) is no then
            give back {ok: no, fs: v042_fs, reason: "bad_fs"}
        end
        if v042_fs.bytes_used < v042_old_len or v042_fs.bytes_used > v042_fs.max_bytes or v042_fs.bytes_peak < v042_fs.bytes_used then
            give back {ok: no, fs: v042_fs, reason: "bad_fs"}
        end
        set v042_used to v042_fs.bytes_used - v042_old_len + v042_new_len
        if v042_used < 0 then
            give back {ok: no, fs: v042_fs, reason: "bad_fs"}
        end
        if v042_used > TMPFS_MAX_BYTES_LIMIT or v042_used > v042_fs.max_bytes then
            give back {ok: no, fs: v042_fs, reason: "no_space"}
        end
        set v042_newfs to fs_clone_raw(v042_fs)
        if v042_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v042_fs), reason: "bad_fs"}
        end
        set v042_newfs.bytes_used to v042_used
        if v042_used > v042_newfs.bytes_peak then
            set v042_newfs.bytes_peak to v042_used
        end
        give back {ok: yes, fs: v042_newfs, reason: "ok"}
    end

    to tmpfs_apply_inode(v044_fs, v044_delta)
        if is_whole_number(v044_delta) is no then
            give back {ok: no, fs: v044_fs, reason: "bad_length"}
        end
        if v044_delta is not 1 and v044_delta is not 0 - 1 then
            give back {ok: no, fs: v044_fs, reason: "bad_length"}
        end
        if valid_integer(v044_fs.inodes_used, 1, TMPFS_MAX_INODES_LIMIT) is no then
            give back {ok: no, fs: v044_fs, reason: "bad_fs"}
        end
        if valid_integer(v044_fs.max_inodes, 1, TMPFS_MAX_INODES_LIMIT) is no then
            give back {ok: no, fs: v044_fs, reason: "bad_fs"}
        end
        if v044_fs.inodes_used > v044_fs.max_inodes then
            give back {ok: no, fs: v044_fs, reason: "bad_fs"}
        end
        set v044_used to v044_fs.inodes_used + v044_delta
        if v044_used < 1 then
            give back {ok: no, fs: v044_fs, reason: "bad_fs"}
        end
        if v044_used > TMPFS_MAX_INODES_LIMIT then
            give back {ok: no, fs: v044_fs, reason: "no_inodes"}
        end
        if v044_used > v044_fs.max_inodes then
            give back {ok: no, fs: v044_fs, reason: "no_inodes"}
        end
        set v044_newfs to fs_clone_raw(v044_fs)
        if v044_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v044_fs), reason: "bad_fs"}
        end
        set v044_newfs.inodes_used to v044_used
        give back {ok: yes, fs: v044_newfs, reason: "ok"}
    end

    to fs_set_inode_accounted(v040z_fs, v040z_path, v040z_inode, v040z_next_inode, v040z_inode_delta, v040z_old_len, v040z_new_len, v040z_ext_id, v040z_ext_size)
        if fs_valid(v040z_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_fs"}
        end
        if valid_inode(v040z_inode) is no then
            give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_inode"}
        end
        if is_record(v040z_fs.root) is no then
            give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_fs"}
        end
        set v040z_root_id to v040z_fs.root.id
        set v040z_prep to path_prepare(v040z_path)
        if v040z_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: v040z_prep.reason}
        end
        set v040z_norm to v040z_prep.path
        set v040z_newfs to fs_clone_raw(v040z_fs)
        if v040z_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_fs"}
        end
        if v040z_norm is "/" then
            if v040z_inode.kind is not "dir" or v040z_inode.name is not "/" or v040z_inode.id is not v040z_root_id then
                give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_inode"}
            end
            set v040z_root_copy to inode_clone_subtree(v040z_inode)
            if v040z_root_copy is nothing then
                give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_inode"}
            end
            set v040z_newfs.root to v040z_root_copy
        else
            set v040z_parts to path_parts(v040z_norm)
            set v040z_res to replace_node_at(v040z_newfs.root, v040z_parts, 0, v040z_inode)
            if v040z_res.ok is no then
                give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: v040z_res.reason}
            end
            set v040z_newfs.root to v040z_res.inode
        end
        if v040z_old_len is not 0 or v040z_new_len is not 0 then
            set v040z_aw to tmpfs_apply_write(v040z_newfs, v040z_old_len, v040z_new_len)
            if v040z_aw.ok is no then
                give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: v040z_aw.reason}
            end
            set v040z_newfs to v040z_aw.fs
        end
        if v040z_inode_delta is not 0 then
            set v040z_ai to tmpfs_apply_inode(v040z_newfs, v040z_inode_delta)
            if v040z_ai.ok is no then
                give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: v040z_ai.reason}
            end
            set v040z_newfs to v040z_ai.fs
        end
        if v040z_next_inode is not 0 then
            set v040z_newfs.next_inode to v040z_next_inode
        end
        if v040z_ext_id is not 0 then
            if valid_integer(v040z_ext_id, 1, MAX_BYTES) is no or valid_integer(v040z_ext_size, 0, MAX_FILE_BYTES) is no then
                give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_inode"}
            end
            if external_refs_has(v040z_newfs.external_refs, v040z_ext_id) is yes then
                give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_fs"}
            end
            set v040z_refs to push(v040z_newfs.external_refs, {id: v040z_ext_id, size: v040z_ext_size})
            set v040z_newfs.external_refs to v040z_refs
            set v040z_newfs.external_ref_ok to yes
        end
        if is_record(v040z_newfs.root) is no or v040z_newfs.root.id is not v040z_root_id then
            give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_inode"}
        end
        if fs_valid(v040z_newfs) is no then
            give back {ok: no, fs: fs_echo_raw(v040z_fs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: fs_echo_new(v040z_newfs), reason: "ok"}
    end

    to fs_set_inode_direct(v040_fs, v040_path, v040_inode)
        if fs_valid(v040_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_fs"}
        end
        if valid_inode(v040_inode) is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
        end
        set v040_dprep to path_prepare(v040_path)
        if v040_dprep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: v040_dprep.reason}
        end
        set v040_dnorm to v040_dprep.path
        if v040_dnorm is "/" then
            if v040_inode.kind is not "dir" or v040_inode.name is not "/" then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
        else
            set v040_existing to walk_lookup(v040_fs, v040_dnorm)
            if v040_existing.ok is no then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: v040_existing.reason}
            end
            if v040_existing.inode.id is not v040_inode.id then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
            if v040_existing.inode.kind is not v040_inode.kind then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
            if v040_existing.inode.name is not v040_inode.name or v040_inode.name is not path_basename(v040_dnorm) then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
        end
        give back fs_set_inode_impl(v040_fs, v040_dnorm, v040_inode)
    end

    to fs_set_inode_membership(v040_fs, v040_path, v040_inode)
        if fs_valid(v040_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_fs"}
        end
        if valid_inode(v040_inode) is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
        end
        set v040_mp to path_prepare(v040_path)
        if v040_mp.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040_fs), reason: v040_mp.reason}
        end
        set v040_mnorm to v040_mp.path
        if v040_mnorm is "/" then
            if v040_inode.kind is not "dir" or v040_inode.name is not "/" then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
        else
            set v040_mexist to tree_lookup_unchecked(v040_fs, v040_mnorm)
            if v040_mexist.ok is no then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "not_found"}
            end
            if v040_mexist.inode.id is not v040_inode.id then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
            if v040_mexist.inode.kind is not v040_inode.kind then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
            if v040_mexist.inode.name is not v040_inode.name or v040_inode.name is not path_basename(v040_mnorm) then
                give back {ok: no, fs: fs_echo_raw(v040_fs), reason: "bad_inode"}
            end
        end
        give back fs_replace_inode_raw(v040_fs, v040_mnorm, v040_inode)
    end

    to fs_set_inode_accounted_public(v040p_fs, v040p_path, v040p_inode)
        if fs_valid(v040p_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: "bad_fs"}
        end
        if valid_inode(v040p_inode) is no then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: "bad_inode"}
        end
        set v040p_prep to path_prepare(v040p_path)
        if v040p_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: v040p_prep.reason}
        end
        set v040p_norm to v040p_prep.path
        set v040p_old_lk to walk_lookup(v040p_fs, v040p_norm)
        if v040p_old_lk.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: v040p_old_lk.reason}
        end
        set v040p_old to v040p_old_lk.inode
        if v040p_old.id is not v040p_inode.id or v040p_old.kind is not v040p_inode.kind then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: "bad_inode"}
        end
        if v040p_norm is "/" then
            if v040p_inode.name is not "/" then
                give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: "bad_inode"}
            end
        else if v040p_inode.name is not path_basename(v040p_norm) then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: "bad_inode"}
        end
        set v040p_old_tree to inode_check_tree(v040p_old, 0, no)
        if v040p_old_tree.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: "bad_fs"}
        end
        set v040p_new_tree to inode_check_tree(v040p_inode, 0, no)
        if v040p_new_tree.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: "bad_inode"}
        end
        if v040p_old_tree.ids is not v040p_new_tree.ids then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: "bad_fs"}
        end
        set v040p_res to fs_set_inode_accounted(v040p_fs, v040p_norm, v040p_inode, 0, 0, v040p_old_tree.bytes, v040p_new_tree.bytes, 0, 0)
        if v040p_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v040p_fs), reason: v040p_res.reason}
        end
        give back v040p_res
    end

    to fs_set_inode(v040_fs, v040_path, v040_inode)
        give back fs_set_inode_accounted_public(v040_fs, v040_path, v040_inode)
    end

    to fs_set_caller(fsc_fs, fsc_caller)
        if fs_valid(fsc_fs) is no then
            give back {ok: no, fs: fs_echo_raw(fsc_fs), reason: "bad_fs", caller_id: 0}
        end
        if valid_integer(fsc_caller, 0, MAX_BYTES) is no then
            give back {ok: no, fs: fs_echo_raw(fsc_fs), reason: "bad_caller", caller_id: fs_caller_id(fsc_fs)}
        end
        set fsc_new to fs_clone_raw(fsc_fs)
        if fsc_new is nothing then
            give back {ok: no, fs: fs_echo_raw(fsc_fs), reason: "bad_fs", caller_id: fs_caller_id(fsc_fs)}
        end
        set fsc_new.caller_id to fsc_caller
        if fs_valid(fsc_new) is no then
            give back {ok: no, fs: fs_echo_raw(fsc_fs), reason: "bad_fs", caller_id: fs_caller_id(fsc_fs)}
        end
        give back {ok: yes, fs: fs_echo_new(fsc_new), caller_id: fsc_caller, reason: "ok"}
    end

    to fs_chown(fco_fs, fco_path, fco_owner)
        if fs_valid(fco_fs) is no then
            give back {ok: no, fs: fs_echo_raw(fco_fs), reason: "bad_fs", path: ""}
        end
        if valid_integer(fco_owner, 0, MAX_BYTES) is no then
            give back {ok: no, fs: fs_echo_raw(fco_fs), reason: "bad_owner", path: ""}
        end
        set fco_prep to fs_path_prepare_live(fco_fs, fco_path)
        if fco_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(fco_fs), reason: fco_prep.reason, path: ""}
        end
        set fco_lk to walk_lookup(fco_fs, fco_prep.path)
        if fco_lk.ok is no then
            give back {ok: no, fs: fs_echo_raw(fco_fs), reason: fco_lk.reason, path: fco_prep.path}
        end
        if inode_owner_id(fco_lk.inode) is not fs_caller_id(fco_fs) then
            give back {ok: no, fs: fs_echo_raw(fco_fs), reason: "not_owner", path: fco_prep.path}
        end
        set fco_clone to inode_clone_subtree(fco_lk.inode)
        if fco_clone is nothing then
            give back {ok: no, fs: fs_echo_raw(fco_fs), reason: "bad_inode", path: fco_prep.path}
        end
        set fco_clone.owner_id to fco_owner
        set fco_set to fs_set_inode(fco_fs, fco_prep.path, fco_clone)
        if fco_set.ok is no then
            give back {ok: no, fs: fs_echo_raw(fco_fs), reason: fco_set.reason, path: fco_prep.path}
        end
        give back {ok: yes, fs: fco_set.fs, path: fco_prep.path, owner_id: fco_owner, reason: "ok"}
    end

    to next_inode_guard(ni_fs)
        if valid_integer(ni_fs.next_inode, 1, MAX_BYTES) is no then
            give back {ok: no, reason: "bad_fs"}
        end
        if ni_fs.next_inode >= MAX_BYTES then
            give back {ok: no, reason: "no_inodes"}
        end
        give back {ok: yes, reason: "ok"}
    end

    to tmpfs_check_write(v041_fs, v041_old_len, v041_new_len, v041_add_inode)
        if valid_integer(v041_old_len, 0, MAX_FILE_BYTES) is no or valid_integer(v041_new_len, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, reason: "bad_length"}
        end
        if valid_integer(v041_fs.bytes_used, 0, TMPFS_MAX_BYTES_LIMIT) is no or valid_integer(v041_fs.max_bytes, 1, TMPFS_MAX_BYTES_LIMIT) is no then
            give back {ok: no, reason: "bad_fs"}
        end
        if valid_integer(v041_fs.inodes_used, 1, TMPFS_MAX_INODES_LIMIT) is no or valid_integer(v041_fs.max_inodes, 1, TMPFS_MAX_INODES_LIMIT) is no then
            give back {ok: no, reason: "bad_fs"}
        end
        if v041_fs.bytes_used < v041_old_len or v041_fs.bytes_used > v041_fs.max_bytes then
            give back {ok: no, reason: "bad_fs"}
        end
        set v041_used to v041_fs.bytes_used - v041_old_len + v041_new_len
        if v041_used < 0 or v041_used > TMPFS_MAX_BYTES_LIMIT then
            give back {ok: no, reason: "no_space"}
        end
        if v041_used > v041_fs.max_bytes then
            give back {ok: no, reason: "no_space"}
        end
        if v041_add_inode is yes then
            if v041_fs.inodes_used > v041_fs.max_inodes then
                give back {ok: no, reason: "bad_fs"}
            end
            if v041_fs.inodes_used + 1 > v041_fs.max_inodes or v041_fs.inodes_used + 1 > TMPFS_MAX_INODES_LIMIT then
                give back {ok: no, reason: "no_inodes"}
            end
        end
        give back {ok: yes, reason: "ok"}
    end

    to tmpfs_check_inode(v043_fs)
        if valid_integer(v043_fs.inodes_used, 1, TMPFS_MAX_INODES_LIMIT) is no or valid_integer(v043_fs.max_inodes, 1, TMPFS_MAX_INODES_LIMIT) is no then
            give back {ok: no, reason: "bad_fs"}
        end
        if v043_fs.inodes_used > v043_fs.max_inodes then
            give back {ok: no, reason: "bad_fs"}
        end
        if v043_fs.inodes_used + 1 > v043_fs.max_inodes or v043_fs.inodes_used + 1 > TMPFS_MAX_INODES_LIMIT then
            give back {ok: no, reason: "no_inodes"}
        end
        give back {ok: yes, reason: "ok"}
    end

    to fs_mkdir_p(v045_fs, v045_path)
        if fs_valid(v045_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v045_fs), reason: "bad_fs", path: ""}
        end
        set v045_prep to fs_path_prepare_live(v045_fs, v045_path)
        if v045_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v045_fs), reason: v045_prep.reason, path: ""}
        end
        set v045_norm to v045_prep.path
        if v045_norm is "/" then
            give back {ok: yes, fs: fs_echo_new(v045_fs), reason: "ok"}
        end
        set v045_parts to path_parts(v045_norm)
        set v045_cur_path to "/"
        set v045_newfs to v045_fs
        set v045_i to 0
        while v045_i < length(v045_parts)
            set v045_name to v045_parts[v045_i]
            set v045_next_path to SimVfs.path_join(v045_cur_path, v045_name)
            set v045_lookup to walk_lookup(v045_newfs, v045_next_path)
            if v045_lookup.ok is yes then
                if v045_lookup.inode.kind is not "dir" then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: "not_dir", path: v045_next_path}
                end
                if inode_executable_by(v045_lookup.inode, fs_caller_id(v045_newfs)) is no then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: "not_searchable", path: v045_next_path}
                end
            else
                set v045_parent_res to walk_lookup(v045_newfs, v045_cur_path)
                if v045_parent_res.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: v045_parent_res.reason, path: v045_cur_path}
                end
                set v045_parent to v045_parent_res.inode
                if v045_parent.kind is not "dir" then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: "not_dir", path: v045_cur_path}
                end
                if inode_executable_by(v045_parent, fs_caller_id(v045_newfs)) is no then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: "not_searchable", path: v045_cur_path}
                end
                if inode_writable_by(v045_parent, fs_caller_id(v045_newfs)) is no then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: "not_writable", path: v045_cur_path}
                end
                set v045_limit_res to tmpfs_check_inode(v045_newfs)
                if v045_limit_res.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: v045_limit_res.reason, path: v045_next_path}
                end
                set v045_ni to next_inode_guard(v045_newfs)
                if v045_ni.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: v045_ni.reason, path: v045_next_path}
                end
                set v045_id to v045_newfs.next_inode
                set v045_new_dir to new_inode(v045_id, "dir", v045_name, 493)
                set v045_new_dir.owner_id to fs_caller_id(v045_fs)
                set v045_added to dir_add_child(v045_parent, v045_new_dir)
                if v045_added.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: v045_added.reason, path: v045_next_path}
                end
                set v045_set_res to fs_set_inode_accounted(v045_newfs, v045_cur_path, v045_added.inode, v045_id + 1, 1, 0, 0, 0, 0)
                if v045_set_res.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v045_fs), reason: v045_set_res.reason, path: v045_cur_path}
                end
                set v045_newfs to v045_set_res.fs
            end
            set v045_cur_path to v045_next_path
            set v045_i to v045_i + 1
        end
        give back {ok: yes, fs: fs_echo_new(v045_newfs), path: v045_norm, reason: "ok"}
    end

    to fs_mkdir(v046_fs, v046_path)
        if fs_valid(v046_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: "bad_fs", path: ""}
        end
        set v046_prep to fs_path_prepare_live(v046_fs, v046_path)
        if v046_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: v046_prep.reason, path: ""}
        end
        set v046_norm to v046_prep.path
        if v046_norm is "/" then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: "exists", path: v046_norm}
        end
        set v046_parent_path to path_parent(v046_norm)
        set v046_name to path_basename(v046_norm)
        set v046_parent_res to walk_lookup(v046_fs, v046_parent_path)
        if v046_parent_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: v046_parent_res.reason, path: v046_parent_path}
        end
        set v046_parent to v046_parent_res.inode
        if v046_parent.kind is not "dir" then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: "not_dir", path: v046_parent_path}
        end
        if inode_executable_by(v046_parent, fs_caller_id(v046_fs)) is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: "not_searchable", path: v046_parent_path}
        end
        if inode_writable_by(v046_parent, fs_caller_id(v046_fs)) is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: "not_writable", path: v046_parent_path}
        end
        if dir_has_child(v046_parent, v046_name) then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: "exists", path: v046_norm}
        end
        set v046_limit_res to tmpfs_check_inode(v046_fs)
        if v046_limit_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: v046_limit_res.reason, path: v046_norm}
        end
        set v046_ni to next_inode_guard(v046_fs)
        if v046_ni.ok is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: v046_ni.reason, path: v046_norm}
        end
        set v046_id to v046_fs.next_inode
        set v046_new_dir to new_inode(v046_id, "dir", v046_name, 493)
        set v046_new_dir.owner_id to fs_caller_id(v046_fs)
        set v046_added to dir_add_child(v046_parent, v046_new_dir)
        if v046_added.ok is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: v046_added.reason, path: v046_norm}
        end
        set v046_set_res to fs_set_inode_accounted(v046_fs, v046_parent_path, v046_added.inode, v046_id + 1, 1, 0, 0, 0, 0)
        if v046_set_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v046_fs), reason: v046_set_res.reason, path: v046_norm}
        end
        set v046_newfs to v046_set_res.fs
        give back {ok: yes, fs: fs_echo_new(v046_newfs), path: v046_norm, reason: "ok"}
    end

    to valid_file_data(v047_data)
        if is_text(v047_data) is no then
            give back no
        end
        set v047_n to utf8_byte_len_capped(v047_data, MAX_FILE_BYTES)
        if v047_n < 0 or v047_n > MAX_FILE_BYTES then
            give back no
        end
        give back yes
    end

    to fs_write_file_impl(v048_fs, v048_path, v048_data, v048_mode, v048_exclusive)
        if fs_valid(v048_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_fs"}
        end
        set v048_prep to fs_path_prepare_live(v048_fs, v048_path)
        if v048_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_prep.reason}
        end
        if is_text(v048_data) is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_data"}
        end
        set v048_cap_len to utf8_byte_len_capped(v048_data, MAX_BLOCK_SPLIT_BYTES)
        if v048_cap_len < 0 then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_data"}
        end
        if v048_cap_len > MAX_BLOCK_SPLIT_BYTES then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "too_large"}
        end
        if valid_file_data(v048_data) is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_data"}
        end
        if valid_integer(v048_mode, 0, 511) is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_mode"}
        end
        set v048_norm to v048_prep.path
        if v048_norm is "/" then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "is_dir"}
        end
        set v048_parent_path to path_parent(v048_norm)
        set v048_name to path_basename(v048_norm)
        set v048_parent_res to walk_lookup(v048_fs, v048_parent_path)
        if v048_parent_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_parent_res.reason, path: v048_parent_path}
        end
        set v048_parent to v048_parent_res.inode
        if v048_parent.kind is not "dir" then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "not_dir", path: v048_parent_path}
        end
        if inode_executable_by(v048_parent, fs_caller_id(v048_fs)) is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "not_searchable", path: v048_parent_path}
        end
        set v048_existing_idx to dir_child_index(v048_parent, v048_name)
        set v048_new_len to v048_cap_len
        if v048_existing_idx >= 0 then
            if v048_exclusive is yes then
                give back {ok: no, fs: fs_echo_raw(v048_fs), path: v048_norm, reason: "exists", created: no, overwrote: no, mode_changed: no}
            end
            set v048_existing to v048_parent.children[v048_existing_idx]
            if v048_existing.kind is "dir" then
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "is_dir"}
            end
            if inode_writable_by(v048_existing, fs_caller_id(v048_fs)) is no then
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "not_writable"}
            end
            if v048_existing.kind is "dev" then
                if v048_fs.kind is "devfs" and v048_existing.target is "null" then
                    set v048_null_inode to inode_clone_subtree(v048_existing)
                    if v048_null_inode is nothing then
                        give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_fs"}
                    end
                    give back {ok: yes, fs: fs_echo_new(v048_fs), path: v048_norm, inode: v048_null_inode, reason: "ok"}
                end
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "is_dev"}
            end
            set v048_old_len to v048_existing.size
            set v048_limit_res to tmpfs_check_write(v048_fs, v048_old_len, v048_new_len, no)
            if v048_limit_res.ok is no then
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_limit_res.reason}
            end
            set v048_new_inode_file to inode_clone_subtree(v048_existing)
            if v048_new_inode_file is nothing then
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_fs"}
            end
            set v048_new_inode_file.data to ""
            set v048_new_inode_file.mode to v048_mode
            set v048_new_blocks to []
            if v048_new_len > 0 then
                set v048_new_blocks to push(v048_new_blocks, {start: 0, data: v048_data, len: v048_new_len})
            end
            set v048_new_inode_file.blocks to v048_new_blocks
            set v048_new_inode_file.size to v048_new_len
            set v048_mode_changed to no
            if v048_existing.mode is not v048_mode then
                set v048_mode_changed to yes
            end
            set v048_repl to dir_replace_child(v048_parent, v048_name, v048_new_inode_file)
            if v048_repl.ok is no then
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_repl.reason}
            end
            set v048_set_res to fs_set_inode_accounted(v048_fs, v048_parent_path, v048_repl.inode, 0, 0, v048_old_len, v048_new_len, 0, 0)
            if v048_set_res.ok is no then
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_set_res.reason}
            end
            set v048_newfs to v048_set_res.fs
            set v048_fdtable to fd_update_inode_group(v048_newfs.fds, v048_newfs.fs_id, v048_existing.id, v048_new_inode_file)
            if v048_fdtable is nothing then
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_fs"}
            end
            set v048_newfs.fds to v048_fdtable
            set v048_out_inode to inode_clone_subtree(v048_new_inode_file)
            if v048_out_inode is nothing then
                give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_fs"}
            end
            give back {ok: yes, fs: fs_echo_new(v048_newfs), path: v048_norm, inode: v048_out_inode, reason: "ok", created: no, overwrote: yes, mode_changed: v048_mode_changed}
        end
        if inode_writable_by(v048_parent, fs_caller_id(v048_fs)) is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "not_writable", path: v048_parent_path}
        end
        set v048_limit_new to tmpfs_check_write(v048_fs, 0, v048_new_len, yes)
        if v048_limit_new.ok is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_limit_new.reason}
        end
        set v048_ni to next_inode_guard(v048_fs)
        if v048_ni.ok is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_ni.reason}
        end
        set v048_id to v048_fs.next_inode
        set v048_new_file to new_inode(v048_id, "file", v048_name, v048_mode)
        set v048_new_file.owner_id to fs_caller_id(v048_fs)
        set v048_new_file.data to ""
        set v048_new_blocks2 to []
        if v048_new_len > 0 then
            set v048_new_blocks2 to push(v048_new_blocks2, {start: 0, data: v048_data, len: v048_new_len})
        end
        set v048_new_file.blocks to v048_new_blocks2
        set v048_new_file.size to v048_new_len
        set v048_added to dir_add_child(v048_parent, v048_new_file)
        if v048_added.ok is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_added.reason}
        end
        set v048_set_res2 to fs_set_inode_accounted(v048_fs, v048_parent_path, v048_added.inode, v048_id + 1, 1, 0, v048_new_len, 0, 0)
        if v048_set_res2.ok is no then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: v048_set_res2.reason}
        end
        set v048_newfs2 to v048_set_res2.fs
        set v048_out_inode2 to inode_clone_subtree(v048_new_file)
        if v048_out_inode2 is nothing then
            give back {ok: no, fs: fs_echo_raw(v048_fs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: fs_echo_new(v048_newfs2), path: v048_norm, inode: v048_out_inode2, reason: "ok", created: yes, overwrote: no, mode_changed: no}
    end

    to fs_write_file(v048w_fs, v048w_path, v048w_data, v048w_mode)
        give back fs_write_file_impl(v048w_fs, v048w_path, v048w_data, v048w_mode, no)
    end

    to fs_create_file(v048c_fs, v048c_path, v048c_data, v048c_mode)
        give back fs_write_file_impl(v048c_fs, v048c_path, v048c_data, v048c_mode, yes)
    end

    to valid_target(v049_target)
        give back device_target_valid(v049_target)
    end

    to fs_mkdev(v050_fs, v050_path, v050_target, v050_mode)
        if fs_valid(v050_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "bad_fs"}
        end
        set v050_prep to fs_path_prepare_live(v050_fs, v050_path)
        if v050_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: v050_prep.reason}
        end
        if valid_target(v050_target) is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "bad_target"}
        end
        if valid_integer(v050_mode, 0, 511) is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "bad_mode"}
        end
        set v050_norm to v050_prep.path
        if v050_norm is "/" then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "is_dir"}
        end
        set v050_parent_path to path_parent(v050_norm)
        set v050_name to path_basename(v050_norm)
        set v050_parent_res to walk_lookup(v050_fs, v050_parent_path)
        if v050_parent_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: v050_parent_res.reason, path: v050_parent_path}
        end
        set v050_parent to v050_parent_res.inode
        if v050_parent.kind is not "dir" then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "not_dir", path: v050_parent_path}
        end
        if inode_executable_by(v050_parent, fs_caller_id(v050_fs)) is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "not_searchable", path: v050_parent_path}
        end
        if inode_writable_by(v050_parent, fs_caller_id(v050_fs)) is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "not_writable", path: v050_parent_path}
        end
        if dir_has_child(v050_parent, v050_name) then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "exists", path: v050_norm}
        end
        set v050_ni to next_inode_guard(v050_fs)
        if v050_ni.ok is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: v050_ni.reason, path: v050_norm}
        end
        set v050_id to v050_fs.next_inode
        set v050_new_dev to new_inode(v050_id, "dev", v050_name, v050_mode)
        set v050_new_dev.owner_id to fs_caller_id(v050_fs)
        set v050_new_dev.target to v050_target
        if v050_fs.kind is "devfs" then
            set v050_new_dev.dev_expose to yes
        end
        set v050_added to dir_add_child(v050_parent, v050_new_dev)
        if v050_added.ok is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: v050_added.reason}
        end
        set v050_set_res to fs_set_inode_accounted(v050_fs, v050_parent_path, v050_added.inode, v050_id + 1, 1, 0, 0, 0, 0)
        if v050_set_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: v050_set_res.reason}
        end
        set v050_newfs to v050_set_res.fs
        set v050_out_dev to inode_clone_subtree(v050_new_dev)
        if v050_out_dev is nothing then
            give back {ok: no, fs: fs_echo_raw(v050_fs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: fs_echo_new(v050_newfs), path: v050_norm, inode: v050_out_dev, reason: "ok"}
    end

    to fs_read_file(v051_fs, v051_path)
        if fs_valid(v051_fs) is no then
            give back {ok: no, reason: "bad_fs", path: ""}
        end
        set v051_prep to fs_path_prepare_live(v051_fs, v051_path)
        if v051_prep.ok is no then
            give back {ok: no, reason: v051_prep.reason, path: ""}
        end
        set v051_norm to v051_prep.path
        set v051_res to walk_lookup(v051_fs, v051_norm)
        if v051_res.ok is no then
            give back {ok: no, reason: v051_res.reason, path: v051_norm}
        end
        set v051_inode to v051_res.inode
        if v051_inode.kind is "dir" then
            give back {ok: no, reason: "is_dir", path: v051_norm}
        end
        if inode_readable_by(v051_inode, fs_caller_id(v051_fs)) is no then
            give back {ok: no, reason: "not_readable", path: v051_norm}
        end
        set v051_out_inode to inode_clone_subtree(v051_inode)
        if v051_out_inode is nothing then
            give back {ok: no, reason: "bad_fs", path: v051_norm}
        end
        if v051_inode.kind is "dev" then
            if v051_inode.target is "null" then
                give back {ok: yes, data: "", inode: v051_out_inode, path: v051_norm, reason: "ok"}
            end
            if v051_inode.dev_expose is yes then
                give back {ok: yes, data: v051_inode.target, inode: v051_out_inode, path: v051_norm, reason: "ok"}
            end
            give back {ok: no, reason: "is_dev", path: v051_norm}
        end
        if v051_inode.size > MAX_MATERIALIZE_BYTES then
            give back {ok: no, reason: "too_large", path: v051_norm}
        end
        set v051_bytes to blocks_read_bytes(v051_inode, 0, v051_inode.size)
        set v051_data to bytes_text(v051_bytes)
        set v051_out_inode.data to v051_data
        give back {ok: yes, data: v051_data, inode: v051_out_inode, path: v051_norm, reason: "ok"}
    end

    to fs_unlink_with(v052_fs, v052_path, v052_external_retain)
        if fs_valid(v052_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: "bad_fs"}
        end
        set v052_prep to fs_path_prepare_live(v052_fs, v052_path)
        if v052_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: v052_prep.reason}
        end
        set v052_norm to v052_prep.path
        if v052_norm is "/" then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: "is_dir"}
        end
        set v052_parent_path to path_parent(v052_norm)
        set v052_name to path_basename(v052_norm)
        set v052_parent_res to walk_lookup(v052_fs, v052_parent_path)
        if v052_parent_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: v052_parent_res.reason}
        end
        set v052_parent to v052_parent_res.inode
        if v052_parent.kind is not "dir" then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: "not_dir"}
        end
        if inode_executable_by(v052_parent, fs_caller_id(v052_fs)) is no then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: "not_searchable"}
        end
        if inode_writable_by(v052_parent, fs_caller_id(v052_fs)) is no then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: "not_writable"}
        end
        set v052_idx to dir_child_index(v052_parent, v052_name)
        if v052_idx < 0 then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: "not_found"}
        end
        set v052_target to v052_parent.children[v052_idx]
        if v052_target.kind is "dir" then
            if length(v052_target.children) > 0 then
                give back {ok: no, fs: fs_echo_raw(v052_fs), reason: "not_empty"}
            end
        end
        set v052_retain to v052_external_retain
        if v052_retain is no then
            if fd_references_inode(v052_fs.fds, v052_fs.fs_id, v052_target.id) is yes then
                set v052_retain to yes
            end
        end
        set v052_removed to dir_remove_child(v052_parent, v052_name)
        if v052_removed.ok is no then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: v052_removed.reason}
        end
        set v052_retain_size to inode_storage_bytes(v052_target)
        set v052_freed to 0
        set v052_inode_delta to 0
        set v052_ext_id to 0
        set v052_ext_size to 0
        if v052_retain is no then
            set v052_freed to v052_retain_size
            set v052_inode_delta to -1
        else
            set v052_ext_id to v052_target.id
            set v052_ext_size to v052_retain_size
        end
        set v052_base to v052_fs
        set v052_set_res to fs_set_inode_accounted(v052_base, v052_parent_path, v052_removed.inode, 0, v052_inode_delta, v052_freed, 0, v052_ext_id, v052_ext_size)
        if v052_set_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: v052_set_res.reason}
        end
        set v052_newfs to v052_set_res.fs
        set v052_outfs to fs_clone_raw(v052_newfs)
        if v052_outfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v052_fs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: v052_outfs, path: v052_norm, reason: "ok"}
    end

    to fs_unlink(v052_fs, v052_path)
        give back fs_unlink_with(v052_fs, v052_path, no)
    end

    to fs_list(v053_fs, v053_path)
        if fs_valid(v053_fs) is no then
            give back {ok: no, reason: "bad_fs", entries: []}
        end
        set v053_prep to fs_path_prepare_live(v053_fs, v053_path)
        if v053_prep.ok is no then
            give back {ok: no, reason: v053_prep.reason, entries: []}
        end
        set v053_norm to v053_prep.path
        set v053_res to walk_lookup(v053_fs, v053_norm)
        if v053_res.ok is no then
            give back {ok: no, reason: v053_res.reason, entries: []}
        end
        if v053_res.inode.kind is not "dir" then
            give back {ok: no, reason: "not_dir", entries: []}
        end
        if inode_readable_by(v053_res.inode, fs_caller_id(v053_fs)) is no then
            give back {ok: no, reason: "not_readable", entries: []}
        end
        set v053_names to []
        for each v053_child in v053_res.inode.children
            set v053_names to push(v053_names, v053_child.name)
        end
        set v053_names to sort(v053_names)
        give back {ok: yes, entries: v053_names, reason: "ok"}
    end

    // Legacy table constructor intentionally clamps malformed or out-of-range
    // limits to MAX_FDS; callers needing rejection validate explicitly first.
    to new_fd_table(v054_limit)
        set v054_n to MAX_FDS
        if valid_integer(v054_limit, 1, MAX_FDS) is yes then
            set v054_n to v054_limit
        end
        set v054_slots to []
        set v054_i to 0
        while v054_i < v054_n
            set v054_slots to push(v054_slots, nothing)
            set v054_i to v054_i + 1
        end
        give back {limit: v054_n, slots: v054_slots, open_count: 0}
    end

    to flags_valid(v055_flags)
        if valid_integer(v055_flags, 0, 3) is no then
            give back no
        end
        if v055_flags is O_READ or v055_flags is O_WRITE or v055_flags is O_RDWR or v055_flags is O_APPEND then
            give back yes
        end
        give back no
    end

    to flags_can_read(v056_flags)
        if v056_flags is O_READ or v056_flags is O_RDWR then
            give back yes
        end
        give back no
    end

    to flags_can_write(v057_flags)
        if v057_flags is O_WRITE or v057_flags is O_RDWR or v057_flags is O_APPEND then
            give back yes
        end
        give back no
    end


    to fd_table_usable(v059_table)
        if valid_fd_table_full(v059_table) is no then
            give back no
        end
        give back yes
    end

    to fd_update_entry(v060_table, v060_fd, v060_entry)
        if is_record(v060_table) is no then
            give back nothing
        end
        if valid_integer(v060_table.limit, 1, MAX_FDS) is no then
            give back nothing
        end
        if is_list(v060_table.slots) is no then
            give back nothing
        end
        if length(v060_table.slots) is not v060_table.limit then
            give back nothing
        end
        if valid_integer(v060_fd, 0, v060_table.limit - 1) is no then
            give back nothing
        end
        set v060_slots to []
        set v060_i to 0
        for each v060_slot in v060_table.slots
            set v060_cloned to nothing
            if v060_i is v060_fd then
                set v060_cloned to fd_entry_clone(v060_entry)
                if v060_entry is not nothing and v060_cloned is nothing then
                    give back nothing
                end
            else
                set v060_cloned to fd_entry_clone(v060_slot)
                if v060_slot is not nothing and v060_cloned is nothing then
                    give back nothing
                end
            end
            set v060_slots to push(v060_slots, v060_cloned)
            set v060_i to v060_i + 1
        end
        give back {limit: v060_table.limit, slots: v060_slots, open_count: v060_table.open_count}
    end

    to fd_alloc(v061_table, v061_path, v061_flags)
        if fd_table_usable(v061_table) is no then
            give back {ok: no, table: v061_table, fd: FD_NONE, reason: "bad_table"}
        end
        if flags_valid(v061_flags) is no then
            give back {ok: no, table: v061_table, fd: FD_NONE, reason: "bad_flags"}
        end
        set v061_prep to path_prepare(v061_path)
        if v061_prep.ok is no then
            give back {ok: no, table: v061_table, fd: FD_NONE, reason: v061_prep.reason}
        end
        set v061_i to 0
        while v061_i < v061_table.limit
            if v061_table.slots[v061_i] is nothing then
                set v061_entry to {
                    fd: v061_i,
                    path: v061_prep.path,
                    flags: v061_flags,
                    offset: 0,
                    open: no,
                    inode: nothing,
                    fs_id: -1,
                    mount_path: "",
                    mounted: no,
                    rel_path: v061_prep.path
                }
                set v061_newtable to fd_update_entry(v061_table, v061_i, v061_entry)
                if v061_newtable is nothing then
                    give back {ok: no, table: v061_table, fd: FD_NONE, reason: "bad_table"}
                end
                set v061_entry_copy to fd_entry_clone(v061_entry)
                if v061_entry_copy is nothing then
                    give back {ok: no, table: v061_table, fd: FD_NONE, reason: "bad_table"}
                end
                give back {ok: yes, table: v061_newtable, fd: v061_i, entry: v061_entry_copy, reason: "ok"}
            end
            set v061_i to v061_i + 1
        end
        give back {ok: no, table: v061_table, fd: FD_NONE, reason: "fd_exhausted"}
    end

    to fd_get(v062_table, v062_fd)
        if fd_table_usable(v062_table) is no then
            give back {ok: no, reason: "bad_table"}
        end
        if valid_integer(v062_fd, 0, v062_table.limit - 1) is no then
            give back {ok: no, reason: "bad_fd"}
        end
        set v062_entry to v062_table.slots[v062_fd]
        if is_record(v062_entry) is no or v062_entry is nothing then
            give back {ok: no, reason: "bad_fd"}
        end
        if valid_fd_entry(v062_entry, v062_table.limit, v062_fd) is no then
            give back {ok: no, reason: "bad_fd"}
        end
        if v062_entry.open is no then
            give back {ok: no, reason: "bad_fd"}
        end
        if v062_entry.inode is nothing or v062_entry.mounted is no and v062_entry.mount_path is not "" then
            give back {ok: no, reason: "bad_fd"}
        end
        set v062_clone to fd_entry_clone(v062_entry)
        if v062_clone is nothing then
            give back {ok: no, reason: "bad_fd"}
        end
        give back {ok: yes, entry: v062_clone, reason: "ok"}
    end

    to fd_close(v063_table, v063_fd)
        if fd_table_usable(v063_table) is no then
            give back {ok: no, table: v063_table, reason: "bad_table"}
        end
        if valid_integer(v063_fd, 0, v063_table.limit - 1) is no then
            give back {ok: no, table: v063_table, reason: "bad_fd"}
        end
        set v063_entry to v063_table.slots[v063_fd]
        if v063_entry is nothing then
            give back {ok: no, table: v063_table, reason: "bad_fd"}
        end
        if v063_entry.open is no then
            if v063_entry.inode is not nothing or v063_entry.fs_id is not 0 - 1 then
                give back {ok: no, table: v063_table, reason: "bad_table"}
            end
            set v063_newtable to fd_update_entry(v063_table, v063_fd, nothing)
            if v063_newtable is nothing then
                give back {ok: no, table: v063_table, reason: "bad_table"}
            end
            give back {ok: yes, table: v063_newtable, reason: "ok"}
        end
        if v063_table.open_count <= 0 then
            give back {ok: no, table: v063_table, reason: "bad_table"}
        end
        set v063_newtable to fd_update_entry(v063_table, v063_fd, nothing)
        if v063_newtable is nothing then
            give back {ok: no, table: v063_table, reason: "bad_table"}
        end
        set v063_newtable.open_count to v063_newtable.open_count - 1
        give back {ok: yes, table: v063_newtable, reason: "ok"}
    end

    to fd_set_offset(v064_table, v064_fd, v064_offset)
        set v064_got to fd_get(v064_table, v064_fd)
        if v064_got.ok is no then
            give back {ok: no, table: v064_table, reason: v064_got.reason}
        end
        if valid_integer(v064_offset, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, table: v064_table, reason: "bad_offset"}
        end
        set v064_old to v064_got.entry
        set v064_entry to fd_entry_make(v064_old.fd, v064_old.path, v064_old.flags, v064_offset, v064_old.inode, v064_old.fs_id, v064_old.mount_path, v064_old.mounted, v064_old.rel_path)
        if v064_entry is nothing then
            give back {ok: no, table: v064_table, reason: "bad_table"}
        end
        set v064_newtable to fd_update_entry(v064_table, v064_fd, v064_entry)
        if v064_newtable is nothing then
            give back {ok: no, table: v064_table, reason: "bad_table"}
        end
        set v064_entry_copy to fd_entry_clone(v064_entry)
        if v064_entry_copy is nothing then
            give back {ok: no, table: v064_table, reason: "bad_table"}
        end
        give back {ok: yes, table: v064_newtable, entry: v064_entry_copy, reason: "ok"}
    end

    to inode_access_allowed(v065_inode, v065_flags, v065_caller)
        if flags_can_read(v065_flags) is yes then
            if inode_readable_by(v065_inode, v065_caller) is no then
                give back {ok: no, reason: "not_readable"}
            end
        end
        if flags_can_write(v065_flags) is yes then
            if inode_writable_by(v065_inode, v065_caller) is no then
                give back {ok: no, reason: "not_writable"}
            end
        end
        give back {ok: yes, reason: "ok"}
    end

    to fs_open(v066_fs, v066_path, v066_flags)
        if fs_valid(v066_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: "bad_fs", path: ""}
        end
        set v066_prep to fs_path_prepare_live(v066_fs, v066_path)
        if v066_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: v066_prep.reason, path: ""}
        end
        if flags_valid(v066_flags) is no then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: "bad_flags", path: v066_prep.path}
        end
        set v066_norm to v066_prep.path
        set v066_lookup to walk_lookup(v066_fs, v066_norm)
        if v066_lookup.ok is no then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: v066_lookup.reason, path: v066_norm}
        end
        set v066_inode to v066_lookup.inode
        if v066_inode.kind is "dir" then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: "is_dir", path: v066_norm}
        end
        set v066_access_res to inode_access_allowed(v066_inode, v066_flags, fs_caller_id(v066_fs))
        if v066_access_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: v066_access_res.reason, path: v066_norm}
        end
        set v066_alloc to fd_alloc(v066_fs.fds, v066_norm, v066_flags)
        if v066_alloc.ok is no then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: v066_alloc.reason, path: v066_norm}
        end
        set v066_old_entry to v066_alloc.entry
        set v066_entry to fd_entry_make(v066_alloc.fd, v066_norm, v066_flags, 0, v066_inode, v066_fs.fs_id, "", no, v066_norm)
        if v066_entry is nothing then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: "bad_fs"}
        end
        set v066_newtable to fd_update_entry(v066_alloc.table, v066_alloc.fd, v066_entry)
        if v066_newtable is nothing then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: "bad_fs"}
        end
        set v066_newtable.open_count to v066_newtable.open_count + 1
        set v066_newfs to fs_clone_raw(v066_fs)
        if v066_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v066_fs), reason: "bad_fs"}
        end
        set v066_newfs.fds to v066_newtable
        set v066_newfs.stat_opens to v066_newfs.stat_opens + 1
        give back {ok: yes, fs: fs_echo_new(v066_newfs), fd: v066_alloc.fd, path: v066_norm, reason: "ok"}
    end

    to fs_close(v067_fs, v067_fd)
        if fs_valid(v067_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v067_fs), reason: "bad_fs"}
        end
        set v067_got to fd_get(v067_fs.fds, v067_fd)
        if v067_got.ok is no then
            give back {ok: no, fs: fs_echo_raw(v067_fs), reason: v067_got.reason}
        end
        set v067_entry to v067_got.entry
        set v067_closed to fd_close(v067_fs.fds, v067_fd)
        if v067_closed.ok is no then
            give back {ok: no, fs: fs_echo_raw(v067_fs), reason: v067_closed.reason}
        end
        set v067_newfs to fs_clone_raw(v067_fs)
        if v067_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v067_fs), reason: "bad_fs"}
        end
        set v067_newfs.fds to v067_closed.table
        set v067_newfs.stat_closes to v067_newfs.stat_closes + 1
        if v067_entry.inode is not nothing then
            set v067_linked to fd_entry_linked_direct(v067_newfs, v067_entry)
            if v067_linked is no then
                if fd_references_inode(v067_closed.table, v067_entry.fs_id, v067_entry.inode.id) is no then
                    set v067_acct_w to tmpfs_apply_write(v067_newfs, inode_storage_bytes(v067_entry.inode), 0)
                    if v067_acct_w.ok is no then
                        give back {ok: no, fs: fs_echo_raw(v067_fs), reason: v067_acct_w.reason}
                    end
                    set v067_newfs to v067_acct_w.fs
                    set v067_acct_i to tmpfs_apply_inode(v067_newfs, -1)
                    if v067_acct_i.ok is no then
                        give back {ok: no, fs: fs_echo_raw(v067_fs), reason: v067_acct_i.reason}
                    end
                    set v067_newfs to v067_acct_i.fs
                    set v067_newfs.external_refs to external_refs_remove(v067_newfs.external_refs, v067_entry.inode.id)
                    if length(v067_newfs.external_refs) > 0 then
                        set v067_newfs.external_ref_ok to yes
                    else
                        set v067_newfs.external_ref_ok to no
                    end
                end
            end
        end
        give back {ok: yes, fs: fs_echo_new(v067_newfs), reason: "ok"}
    end

    to fd_linked_inode(v068_fs, v068_entry)
        if v068_entry.inode is nothing then
            give back nothing
        end
        if v068_entry.fs_id is not v068_fs.fs_id then
            give back v068_entry.inode
        end
        set v068_lookup to tree_lookup_unchecked(v068_fs, v068_entry.path)
        if v068_lookup.ok is yes then
            if v068_lookup.inode.id is v068_entry.inode.id then
                give back v068_lookup.inode
            end
        end
        give back v068_entry.inode
    end

    to fd_inode_linked(v069_fs, v069_entry)
        if v069_entry.inode is nothing then
            give back no
        end
        if v069_entry.fs_id is not v069_fs.fs_id then
            give back no
        end
        set v069_lookup to tree_lookup_unchecked(v069_fs, v069_entry.path)
        if v069_lookup.ok is no then
            give back no
        end
        if v069_lookup.inode.id is v069_entry.inode.id then
            give back yes
        end
        give back no
    end

    to inode_dev_read_data(v070_inode)
        if v070_inode.target is "null" then
            give back {ok: yes, data: "", reason: "ok"}
        end
        if v070_inode.dev_expose is yes then
            give back {ok: yes, data: v070_inode.target, reason: "ok"}
        end
        give back {ok: no, reason: "is_dev"}
    end

    to fd_read_inode(v071_inode, v071_flags, v071_offset, v071_length, v071_caller)
        if flags_can_read(v071_flags) is no then
            give back {ok: no, reason: "not_readable"}
        end
        if is_record(v071_inode) is no then
            give back {ok: no, reason: "bad_fd"}
        end
        if v071_inode.kind is "dir" then
            give back {ok: no, reason: "is_dir"}
        end
        if inode_readable_by(v071_inode, v071_caller) is no then
            give back {ok: no, reason: "not_readable"}
        end
        if valid_integer(v071_offset, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, reason: "bad_offset"}
        end
        if valid_integer(v071_length, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, reason: "bad_length"}
        end
        set v071_total to 0
        set v071_dev_bytes to []
        if v071_inode.kind is "dev" then
            set v071_dev_res to inode_dev_read_data(v071_inode)
            if v071_dev_res.ok is no then
                give back {ok: no, reason: v071_dev_res.reason}
            end
            set v071_dev_bytes to bytes_from_text(v071_dev_res.data)
            set v071_total to length(v071_dev_bytes)
        else
            if valid_integer(v071_inode.size, 0, MAX_FILE_BYTES) is no then
                give back {ok: no, reason: "bad_fd"}
            end
            set v071_total to v071_inode.size
        end
        if v071_offset >= v071_total then
            give back {ok: yes, data: "", eof: yes, take: 0, offset: v071_offset, reason: "ok"}
        end
        set v071_take_n to v071_length
        set v071_avail to v071_total - v071_offset
        if v071_take_n > v071_avail then
            set v071_take_n to v071_avail
        end
        if v071_take_n > TMPFS_MAX_IO_BYTES then
            give back {ok: no, reason: "too_large"}
        end
        if v071_take_n > MAX_MATERIALIZE_BYTES then
            set v071_take_n to MAX_MATERIALIZE_BYTES
        end
        set v071_chunk to []
        if v071_inode.kind is "dev" then
            set v071_dev_res to byte_slice_checked(v071_dev_bytes, v071_offset, v071_take_n)
            if v071_dev_res.ok is no then
                give back {ok: no, reason: "bad_fs"}
            end
            set v071_chunk to v071_dev_res.data
        else
            set v071_chunk to blocks_read_bytes(v071_inode, v071_offset, v071_take_n)
        end
        if length(v071_chunk) is not v071_take_n then
            give back {ok: no, reason: "bad_fs"}
        end
        set v071_new_offset to v071_offset + v071_take_n
        set v071_at_eof to no
        if v071_new_offset >= v071_total then
            set v071_at_eof to yes
        end
        give back {ok: yes, data: bytes_text(v071_chunk), eof: v071_at_eof, take: v071_take_n, offset: v071_new_offset, reason: "ok"}
    end

    to fd_write_inode(v072_target_fs, v072_inode, v072_flags, v072_offset, v072_data, v072_linked_path, v072_linked, v072_account, v072_caller)
        if fs_valid(v072_target_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_fs"}
        end
        if flags_can_write(v072_flags) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "not_writable"}
        end
        if is_record(v072_inode) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_fd"}
        end
        if v072_inode.kind is "dir" then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "is_dir"}
        end
        if inode_writable_by(v072_inode, v072_caller) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "not_writable"}
        end
        if valid_integer(v072_offset, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_offset"}
        end
        set v072_write_at to v072_offset
        if v072_flags is O_APPEND then
            set v072_write_at to v072_inode.size
        end
        if valid_integer(v072_write_at, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_offset"}
        end
        if v072_inode.kind is "dev" then
            if v072_target_fs.kind is "devfs" and v072_inode.target is "null" then
                set v072_dev_inode to inode_clone_subtree(v072_inode)
                if v072_dev_inode is nothing then
                    give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_fs"}
                end
                give back {ok: yes, fs: fs_echo_new(v072_target_fs), inode: v072_dev_inode, offset: v072_offset, size: 0, written: 0, reason: "ok"}
            end
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "is_dev"}
        end
        if is_text(v072_data) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_data"}
        end
        set v072_cap_len to utf8_byte_len_capped(v072_data, TMPFS_MAX_IO_BYTES)
        if v072_cap_len < 0 then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_data"}
        end
        if v072_cap_len > TMPFS_MAX_IO_BYTES then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "too_large"}
        end
        if valid_file_data(v072_data) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_data"}
        end
        set v072_old_len to v072_inode.size
        set v072_mid to bytes_from_text(v072_data)
        set v072_mid_len to length(v072_mid)
        if v072_mid_len is 0 then
            set v072_zero_inode to inode_clone_subtree(v072_inode)
            if v072_zero_inode is nothing then
                give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_fs"}
            end
            give back {ok: yes, fs: fs_echo_new(v072_target_fs), inode: v072_zero_inode, offset: v072_offset, size: 0, written: 0, reason: "ok"}
        end
        set v072_write_end to v072_write_at + v072_mid_len
        if v072_write_end > MAX_FILE_BYTES then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "no_space"}
        end
        set v072_new_len to v072_old_len
        if v072_write_end > v072_new_len then
            set v072_new_len to v072_write_end
        end
        if v072_account is yes then
            set v072_limit_res to tmpfs_check_write(v072_target_fs, v072_old_len, v072_new_len, no)
            if v072_limit_res.ok is no then
                give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: v072_limit_res.reason}
            end
        end
        set v072_edit_check to blocks_edit_check(inode_blocks(v072_inode), v072_write_at, v072_mid_len)
        if v072_edit_check.ok is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: v072_edit_check.reason}
        end
        set v072_new_blocks to blocks_write(inode_blocks(v072_inode), v072_write_at, v072_mid)
        if is_list(v072_new_blocks) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "too_many_extents"}
        end
        if length(v072_new_blocks) > MAX_FILE_EXTENTS then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "too_many_extents"}
        end
        if blocks_valid(v072_new_blocks, v072_new_len) is no then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_fs"}
        end
        set v072_new_inode_file to inode_clone_subtree(v072_inode)
        if v072_new_inode_file is nothing then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_fs"}
        end
        set v072_new_inode_file.data to ""
        set v072_new_inode_file.blocks to v072_new_blocks
        set v072_new_inode_file.size to v072_new_len
        set v072_newfs to fs_clone_raw(v072_target_fs)
        if v072_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: "bad_fs"}
        end
        if v072_linked is yes then
            set v072_set_res to fs_set_inode_membership(v072_newfs, v072_linked_path, v072_new_inode_file)
            if v072_set_res.ok is no then
                give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: v072_set_res.reason}
            end
            set v072_newfs to v072_set_res.fs
        end
        if v072_account is yes then
            set v072_acct to tmpfs_apply_write(v072_newfs, v072_old_len, v072_new_len)
            if v072_acct.ok is no then
                give back {ok: no, fs: fs_echo_raw(v072_target_fs), reason: v072_acct.reason}
            end
            set v072_newfs to v072_acct.fs
        end
        give back {ok: yes, fs: fs_echo_new(v072_newfs), inode: v072_new_inode_file, offset: v072_write_at + v072_mid_len, size: v072_mid_len, written: v072_mid_len, reason: "ok"}
    end

    to fs_read_fd(v073_fs, v073_fd, v073_length)
        if fs_valid(v073_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v073_fs), reason: "bad_fs"}
        end
        set v073_got to fd_get(v073_fs.fds, v073_fd)
        if v073_got.ok is no then
            give back {ok: no, fs: fs_echo_raw(v073_fs), reason: v073_got.reason}
        end
        if valid_integer(v073_length, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, fs: fs_echo_raw(v073_fs), reason: "bad_length"}
        end
        set v073_entry to v073_got.entry
        if v073_entry.inode is nothing then
            give back {ok: no, fs: fs_echo_raw(v073_fs), reason: "bad_fd"}
        end
        set v073_inode to fd_linked_inode(v073_fs, v073_entry)
        set v073_read_res to fd_read_inode(v073_inode, v073_entry.flags, v073_entry.offset, v073_length, fs_caller_id(v073_fs))
        if v073_read_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v073_fs), reason: v073_read_res.reason}
        end
        set v073_new_entry to fd_entry_make(v073_entry.fd, v073_entry.path, v073_entry.flags, v073_read_res.offset, v073_inode, v073_entry.fs_id, v073_entry.mount_path, v073_entry.mounted, v073_entry.rel_path)
        if v073_new_entry is nothing then
            give back {ok: no, fs: fs_echo_raw(v073_fs), reason: "bad_fs"}
        end
        set v073_newtable to fd_update_entry(v073_fs.fds, v073_fd, v073_new_entry)
        if v073_newtable is nothing then
            give back {ok: no, fs: fs_echo_raw(v073_fs), reason: "bad_fs"}
        end
        set v073_newfs to fs_clone_raw(v073_fs)
        if v073_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v073_fs), reason: "bad_fs"}
        end
        set v073_newfs.fds to v073_newtable
        set v073_newfs.stat_reads to v073_newfs.stat_reads + 1
        give back {ok: yes, fs: fs_echo_new(v073_newfs), data: v073_read_res.data, eof: v073_read_res.eof, read: v073_read_res.take, offset: v073_read_res.offset, reason: "ok"}
    end

    to fs_write_fd(v074_fs, v074_fd, v074_data)
        if fs_valid(v074_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_fs"}
        end
        set v074_got to fd_get(v074_fs.fds, v074_fd)
        if v074_got.ok is no then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: v074_got.reason}
        end
        set v074_entry to v074_got.entry
        if v074_entry.inode is nothing then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_fd"}
        end
        if is_text(v074_data) is no then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_data"}
        end
        set v074_cap_len to utf8_byte_len_capped(v074_data, TMPFS_MAX_IO_BYTES)
        if v074_cap_len < 0 then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_data"}
        end
        if v074_cap_len > TMPFS_MAX_IO_BYTES then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "too_large"}
        end
        if valid_file_data(v074_data) is no then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_data"}
        end
        set v074_linked to fd_inode_linked(v074_fs, v074_entry)
        set v074_inode to v074_entry.inode
        if v074_linked is yes then
            set v074_inode to fd_linked_inode(v074_fs, v074_entry)
        end
        set v074_write_res to fd_write_inode(v074_fs, v074_inode, v074_entry.flags, v074_entry.offset, v074_data, v074_entry.path, v074_linked, yes, fs_caller_id(v074_fs))
        if v074_write_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: v074_write_res.reason}
        end
        set v074_table0 to fd_update_inode_group(v074_write_res.fs.fds, v074_entry.fs_id, v074_entry.inode.id, v074_write_res.inode)
        if v074_table0 is nothing then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_fs"}
        end
        set v074_new_entry to fd_entry_make(v074_entry.fd, v074_entry.path, v074_entry.flags, v074_write_res.offset, v074_write_res.inode, v074_entry.fs_id, v074_entry.mount_path, v074_entry.mounted, v074_entry.rel_path)
        if v074_new_entry is nothing then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_fs"}
        end
        set v074_newtable to fd_update_entry(v074_table0, v074_fd, v074_new_entry)
        if v074_newtable is nothing then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_fs"}
        end
        set v074_newfs to v074_write_res.fs
        if v074_linked is no then
            if external_refs_has(v074_newfs.external_refs, v074_entry.inode.id) is yes then
                set v074_refs to external_refs_update(v074_newfs.external_refs, v074_entry.inode.id, inode_storage_bytes(v074_write_res.inode))
                set v074_newfs.external_refs to v074_refs
                set v074_newfs.external_ref_ok to yes
            end
        end
        set v074_newfs.fds to v074_newtable
        set v074_newfs.stat_writes to v074_newfs.stat_writes + 1
        set v074_out_inode to inode_clone_subtree(v074_write_res.inode)
        if v074_out_inode is nothing then
            give back {ok: no, fs: fs_echo_raw(v074_fs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: fs_echo_new(v074_newfs), size: v074_write_res.size, written: v074_write_res.written, offset: v074_write_res.offset, inode: v074_out_inode, reason: "ok"}
    end

    to new_mount(v075_path, v075_fs)
        set v075_prep to path_prepare(v075_path)
        set v075_path_out to ""
        if v075_prep.ok is yes then
            set v075_path_out to v075_prep.path
        end
        set v075_clone to fs_echo_raw(v075_fs)
        give back {path: v075_path_out, fs: v075_clone}
    end

    to replace_direct_mount_fs(rdf_vfs, rdf_path, rdf_newfs)
        if is_record(rdf_vfs) is no or is_list(rdf_vfs.mounts) is no then
            give back {ok: no, fs: rdf_vfs, reason: "bad_fs"}
        end
        set rdf_found to no
        set rdf_mounts to []
        for each rdf_m in rdf_vfs.mounts
            if is_record(rdf_m) is yes and rdf_m.path is rdf_path then
                set rdf_mounts to push(rdf_mounts, new_mount(rdf_m.path, rdf_newfs))
                set rdf_found to yes
            else
                set rdf_mc to mount_clone_depth(rdf_m, 0)
                if rdf_mc is nothing then
                    give back {ok: no, fs: fs_echo_raw(rdf_vfs), reason: "bad_fs"}
                end
                set rdf_mounts to push(rdf_mounts, rdf_mc)
            end
        end
        if rdf_found is no then
            give back {ok: no, fs: fs_echo_raw(rdf_vfs), reason: "not_found"}
        end
        set rdf_out to fs_clone_raw(rdf_vfs)
        if rdf_out is nothing then
            give back {ok: no, fs: fs_echo_raw(rdf_vfs), reason: "bad_fs"}
        end
        set rdf_out.mounts to rdf_mounts
        give back {ok: yes, fs: rdf_out, reason: "ok"}
    end

    to vfs_update_mount_fs_raw(v090_vfs, v090_mount_path, v090_new_mount_fs)
        if is_record(v090_vfs) is no or is_list(v090_vfs.mounts) is no then
            give back {ok: no, fs: v090_vfs, reason: "bad_fs"}
        end
        set v090_cur_fs to v090_vfs
        set v090_rem to v090_mount_path
        set v090_stack to []
        set v090_depth to 0
        set v090_detach_fs to nothing
        while v090_depth <= 8
            if is_record(v090_cur_fs) is no or is_list(v090_cur_fs.mounts) is no then
                give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_fs"}
            end
            for each v090_chk in v090_cur_fs.mounts
                if is_record(v090_chk) is no or is_text(v090_chk.path) is no or is_record(v090_chk.fs) is no then
                    give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_fs"}
                end
            end
            set v090_exact to no
            for each v090_m in v090_cur_fs.mounts
                if v090_m.path is v090_rem then
                    set v090_exact to yes
                end
            end
            if v090_exact is yes then
                set v090_exact_lk to lookup_access_allowed(walk_lookup(v090_cur_fs, v090_rem), fs_caller_id(v090_cur_fs))
                if v090_exact_lk.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: v090_exact_lk.reason}
                end
                set v090_old_fs to nothing
                for each v090_m2 in v090_cur_fs.mounts
                    if v090_m2.path is v090_rem then
                        set v090_old_fs to v090_m2.fs
                    end
                end
                if v090_old_fs is not nothing then
                    if v090_old_fs.fs_id is not v090_new_mount_fs.fs_id and vfs_fd_references_fs_id(v090_vfs, v090_old_fs.fs_id) is yes then
                        set v090_detach_fs to fs_clone_raw(v090_old_fs)
                        if v090_detach_fs is nothing then
                            give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_fs"}
                        end
                        set v090_detach_fs.mounts to []
                    end
                end
                set v090_rep to replace_direct_mount_fs(v090_cur_fs, v090_rem, v090_new_mount_fs)
                if v090_rep.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: v090_rep.reason}
                end
                set v090_new_cur to v090_rep.fs
                set v090_i to length(v090_stack) - 1
                while v090_i >= 0
                    set v090_frame to v090_stack[v090_i]
                    set v090_parent_fs to v090_frame.fs
                    set v090_parent_path to v090_frame.path
                    set v090_rep2 to replace_direct_mount_fs(v090_parent_fs, v090_parent_path, v090_new_cur)
                    if v090_rep2.ok is no then
                        give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: v090_rep2.reason}
                    end
                    set v090_new_cur to v090_rep2.fs
                    set v090_i to v090_i - 1
                end
                if v090_detach_fs is not nothing then
                    set v090_det_list to []
                    if is_list(v090_new_cur.detached) is yes then
                        set v090_det_list to v090_new_cur.detached
                    else if v090_new_cur.detached is not nothing then
                        give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_fs"}
                    end
                    set v090_det_list to push(v090_det_list, v090_detach_fs)
                    set v090_new_cur.detached to v090_det_list
                end
                give back {ok: yes, fs: v090_new_cur, reason: "ok"}
            end
            set v090_best to nothing
            set v090_best_len to -1
            for each v090_m in v090_cur_fs.mounts
                if v090_rem is not v090_m.path then
                    if starts_with(v090_rem, v090_m.path + "/") is yes then
                        set v090_mplen to str_len(v090_m.path)
                        if v090_mplen > v090_best_len then
                            set v090_best to v090_m
                            set v090_best_len to v090_mplen
                        end
                    end
                end
            end
            if v090_best is nothing then
                give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "not_found"}
            end
            set v090_best_path to v090_best.path
            set v090_best_fs to v090_best.fs
            if is_record(v090_best_fs) is no then
                give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_fs"}
            end
            set v090_bound_lk to lookup_access_allowed(walk_lookup(v090_cur_fs, v090_best_path), fs_caller_id(v090_cur_fs))
            if v090_bound_lk.ok is no then
                give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: v090_bound_lk.reason}
            end
            if starts_with(v090_rem, v090_best_path + "/") is no then
                give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "not_found"}
            end
            set v090_suffix_res to str_slice_checked(v090_rem, str_len(v090_best_path), str_len(v090_rem) - str_len(v090_best_path))
            if v090_suffix_res.ok is no or v090_suffix_res.data is "" then
                give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "not_found"}
            end
            set v090_suffix to v090_suffix_res.data
            set v090_stack to push(v090_stack, {fs: v090_cur_fs, path: v090_best_path})
            set v090_cur_fs to v090_best_fs
            set v090_rem to v090_suffix
            set v090_depth to v090_depth + 1
        end
        give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "not_found"}
    end

    to vfs_update_mount_fs(v090_vfs, v090_mount_path, v090_new_mount_fs)
        if is_record(v090_vfs) is no or fs_valid(v090_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_fs"}
        end
        if is_record(v090_new_mount_fs) is no or fs_valid(v090_new_mount_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_fs"}
        end
        if is_text(v090_mount_path) is no then
            give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_path"}
        end
        set v090_mp to path_prepare(v090_mount_path)
        if v090_mp.ok is no or v090_mp.path is not v090_mount_path or v090_mount_path is "/" then
            give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_path"}
        end
        set v090_raw to vfs_update_mount_fs_raw(v090_vfs, v090_mount_path, v090_new_mount_fs)
        if v090_raw.ok is no then
            give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: v090_raw.reason}
        end
        if fs_valid(v090_raw.fs) is no then
            give back {ok: no, fs: fs_echo_raw(v090_vfs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: v090_raw.fs, reason: "ok"}
    end

    to vfs_apply_mount_fs(vam_vfs, vam_mount_path, vam_new_mount_fs)
        if is_record(vam_vfs) is no then
            give back {ok: no, fs: vam_vfs, reason: "bad_fs"}
        end
        if is_list(vam_vfs.mounts) is no then
            give back {ok: no, fs: fs_echo_raw(vam_vfs), reason: "bad_fs"}
        end
        if is_record(vam_new_mount_fs) is no then
            give back {ok: no, fs: fs_echo_raw(vam_vfs), reason: "bad_fs"}
        end
        set vam_raw to vfs_update_mount_fs_raw(vam_vfs, vam_mount_path, vam_new_mount_fs)
        if vam_raw.ok is no then
            give back {ok: no, fs: fs_echo_raw(vam_vfs), reason: vam_raw.reason}
        end
        if fs_valid(vam_raw.fs) is no then
            give back {ok: no, fs: fs_echo_raw(vam_vfs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: vam_raw.fs, reason: "ok"}
    end

    to mount_path_matches(mp_path, mp_mount)
        if is_text(mp_path) is no or is_text(mp_mount) is no then
            give back no
        end
        set mp_plen to utf8_byte_len_capped(mp_path, MAX_PATH)
        if mp_plen <= 0 or mp_plen > MAX_PATH then
            give back no
        end
        if mount_path_valid(mp_mount) is no then
            give back no
        end
        if mp_mount is "/" then
            give back yes
        end
        if mp_path is mp_mount then
            give back yes
        end
        if starts_with(mp_path, mp_mount + "/") is yes then
            give back yes
        end
        give back no
    end

    to mount_find_longest(mf_fs, mf_path)
        set mf_best to nothing
        set mf_best_len to -1
        if is_record(mf_fs) is no then
            give back nothing
        end
        if is_list(mf_fs.mounts) is no then
            give back nothing
        end
        if length(mf_fs.mounts) > 64 then
            give back nothing
        end
        if is_text(mf_path) is no then
            give back nothing
        end
        for each mf_m in mf_fs.mounts
            if is_record(mf_m) is no then
                give back nothing
            end
            if is_record(mf_m.fs) is no then
                give back nothing
            end
            if mount_path_valid(mf_m.path) is no then
                give back nothing
            end
            if mount_path_matches(mf_path, mf_m.path) is yes then
                set mf_mlen to str_len(mf_m.path)
                if mf_mlen > mf_best_len then
                    set mf_best to mf_m
                    set mf_best_len to mf_mlen
                end
            end
        end
        give back mf_best
    end

    to fs_collect_ids(fc_fs)
        set fc_out to []
        if is_record(fc_fs) is no then
            give back fc_out
        end
        set fc_stack to [{fs: fc_fs, depth: 0}]
        set fc_seen to []
        set fc_nodes to 0
        while length(fc_stack) > 0
            if fc_nodes >= 512 then
                give back []
            end
            set fc_last to length(fc_stack) - 1
            set fc_frame to fc_stack[fc_last]
            set fc_stack to take(fc_stack, fc_last)
            set fc_cur to fc_frame.fs
            set fc_d to fc_frame.depth
            if is_whole_number(fc_d) is no or fc_d < 0 or fc_d > 8 then
                give back []
            end
            if is_record(fc_cur) is no then
                give back []
            end
            if valid_integer(fc_cur.fs_id, 1, MAX_BYTES) is no then
                give back []
            end
            if contains(fc_seen, fc_cur.fs_id) is yes then
                give back []
            end
            set fc_seen to push(fc_seen, fc_cur.fs_id)
            set fc_nodes to fc_nodes + 1
            set fc_out to push(fc_out, fc_cur.fs_id)
            if is_list(fc_cur.mounts) is no then
                give back []
            end
            if length(fc_cur.mounts) > 64 then
                give back []
            end
            set fc_det_n to 0
            if is_list(fc_cur.detached) is yes then
                set fc_det_n to length(fc_cur.detached)
            else if fc_cur.detached is not nothing then
                give back []
            end
            if fc_det_n > 64 then
                give back []
            end
            if length(fc_seen) + length(fc_stack) + length(fc_cur.mounts) + fc_det_n > 512 then
                give back []
            end
            for each fc_m in fc_cur.mounts
                if is_record(fc_m) is no or is_record(fc_m.fs) is no or is_text(fc_m.path) is no then
                    give back []
                end
                set fc_stack to push(fc_stack, {fs: fc_m.fs, depth: fc_d + 1})
            end
            if is_list(fc_cur.detached) is yes then
                for each fc_det in fc_cur.detached
                    if is_record(fc_det) is no then
                        give back []
                    end
                    set fc_stack to push(fc_stack, {fs: fc_det, depth: fc_d + 1})
                end
            end
        end
        give back fc_out
    end

    to mount_ids_overlap(mo_a, mo_b)
        for each mo_x in mo_a
            if contains(mo_b, mo_x) is yes then
                give back yes
            end
        end
        give back no
    end

    to fs_mount(v076_fs, v076_path, v076_mounted_fs)
        if fs_valid(v076_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        set v076_prep to vfs_path_prepare(v076_fs, v076_path)
        if v076_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: v076_prep.reason}
        end
        if is_record(v076_mounted_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        if is_list(v076_mounted_fs.external_refs) is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        if length(v076_mounted_fs.external_refs) > 0 then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        if fs_valid(v076_mounted_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        if v076_mounted_fs.kind is not "tmpfs" and v076_mounted_fs.kind is not "devfs" and v076_mounted_fs.kind is not "tarfs" and v076_mounted_fs.kind is not "vfs" and v076_mounted_fs.kind is not "ramfs" then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        if v076_mounted_fs.fs_id is v076_fs.fs_id then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        set v076_norm to v076_prep.path
        if v076_norm is "/" then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_path"}
        end
        set v076_recv_ids to fs_collect_ids(v076_fs)
        set v076_cand_ids to fs_collect_ids(v076_mounted_fs)
        if mount_ids_overlap(v076_recv_ids, v076_cand_ids) is yes then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        set v076_cur_fs to v076_fs
        set v076_cur_path to v076_norm
        set v076_stack to []
        set v076_depth to 0
        set v076_keep_going to yes
        while v076_keep_going is yes and v076_depth <= 8
            set v076_best to mount_find_longest(v076_cur_fs, v076_cur_path)
            if v076_best is nothing then
                set v076_keep_going to no
            else if v076_best.path is v076_cur_path then
                set v076_keep_going to no
            else
                set v076_best_path to v076_best.path
                set v076_best_fs to v076_best.fs
                if starts_with(v076_cur_path, v076_best_path + "/") is no then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_path"}
                end
                set v076_suffix_res to str_slice_checked(v076_cur_path, str_len(v076_best_path), str_len(v076_cur_path) - str_len(v076_best_path))
                if v076_suffix_res.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_path"}
                end
                set v076_suffix to v076_suffix_res.data
                if v076_suffix is "" or path_is_abs(v076_suffix) is no then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_path"}
                end
                set v076_bound_lk to lookup_access_allowed(walk_lookup(v076_cur_fs, v076_best_path), fs_caller_id(v076_cur_fs))
                if v076_bound_lk.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: v076_bound_lk.reason}
                end
                set v076_stack to push(v076_stack, {fs: v076_cur_fs, path: v076_best_path})
                set v076_cur_fs to v076_best_fs
                set v076_cur_path to v076_suffix
                set v076_depth to v076_depth + 1
            end
        end
        set v076_exact to nothing
        for each v076_m in v076_cur_fs.mounts
            if v076_m.path is v076_cur_path then
                set v076_exact to v076_m
            end
        end
        set v076_newfs to v076_cur_fs
        set v076_mk to fs_mkdir_p(v076_newfs, v076_cur_path)
        if v076_mk.ok is no then
            set v076_existing to walk_lookup(v076_newfs, v076_cur_path)
            if v076_existing.ok is no then
                give back {ok: no, fs: fs_echo_raw(v076_fs), reason: v076_mk.reason}
            end
            if v076_existing.inode.kind is not "dir" then
                give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "not_dir"}
            end
        else
            set v076_newfs to v076_mk.fs
        end
        set v076_mp_check to walk_lookup(v076_newfs, v076_cur_path)
        if v076_mp_check.ok is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: v076_mp_check.reason}
        end
        if v076_mp_check.inode.kind is not "dir" then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "not_dir"}
        end
        if inode_executable_by(v076_mp_check.inode, fs_caller_id(v076_newfs)) is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "not_searchable"}
        end
        if inode_writable_by(v076_mp_check.inode, fs_caller_id(v076_newfs)) is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "not_writable"}
        end
        set v076_target to fs_echo_raw(v076_mounted_fs)
        if is_record(v076_target) is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        set v076_preserve to []
        set v076_detach to []
        if v076_exact is not nothing then
            if vfs_fd_references_fs_id(v076_fs, v076_exact.fs.fs_id) is yes then
                set v076_det_clone to fs_clone_raw(v076_exact.fs)
                if v076_det_clone is nothing then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
                end
                set v076_det_clone.mounts to []
                set v076_detach to push(v076_detach, v076_det_clone)
            end
            for each v076_oldm in v076_exact.fs.mounts
                set v076_oldfs_clone to fs_clone_raw(v076_oldm.fs)
                if v076_oldfs_clone is nothing then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
                end
                set v076_preserve to push(v076_preserve, {path: v076_oldm.path, fs: v076_oldfs_clone})
            end
        end
        set v076_mounts to []
        for each v076_m in v076_newfs.mounts
            if v076_exact is not nothing and v076_m.path is v076_cur_path then
                set v076_mounts to v076_mounts
            else if starts_with(v076_m.path, v076_cur_path + "/") is yes then
                set v076_suffix2_res to str_slice_checked(v076_m.path, str_len(v076_cur_path), str_len(v076_m.path) - str_len(v076_cur_path))
                if v076_suffix2_res.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
                end
                set v076_suffix2 to v076_suffix2_res.data
                if v076_suffix2 is not "" then
                    set v076_suffix_fs to fs_clone_raw(v076_m.fs)
                    if v076_suffix_fs is nothing then
                        give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
                    end
                    set v076_preserve to push(v076_preserve, {path: v076_suffix2, fs: v076_suffix_fs})
                end
            else
                set v076_mc to mount_clone_depth(v076_m, 0)
                if v076_mc is nothing then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
                end
                set v076_mounts to push(v076_mounts, v076_mc)
            end
        end
        set v076_target_mounts to []
        for each v076_tm in v076_target.mounts
            set v076_tmc to mount_clone_depth(v076_tm, 0)
            if v076_tmc is nothing then
                give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
            end
            set v076_target_mounts to push(v076_target_mounts, v076_tmc)
        end
        for each v076_pm in v076_preserve
            set v076_pm_exists to no
            for each v076_tm in v076_target_mounts
                if v076_tm.path is v076_pm.path then
                    set v076_pm_exists to yes
                end
            end
            if v076_pm_exists is no then
                set v076_pmk to fs_mkdir_p(v076_target, v076_pm.path)
                if v076_pmk.ok is no then
                    give back {ok: no, fs: fs_echo_raw(v076_fs), reason: v076_pmk.reason}
                end
                set v076_target to v076_pmk.fs
                set v076_target_mounts to push(v076_target_mounts, new_mount(v076_pm.path, v076_pm.fs))
            end
        end
        set v076_target.mounts to v076_target_mounts
        set v076_mounts to push(v076_mounts, new_mount(v076_cur_path, v076_target))
        set v076_new_cur to fs_clone_raw(v076_newfs)
        if v076_new_cur is nothing then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        set v076_new_cur.mounts to v076_mounts
        set v076_i to length(v076_stack) - 1
        while v076_i >= 0
            set v076_frame to v076_stack[v076_i]
            set v076_parent_fs to v076_frame.fs
            set v076_parent_path to v076_frame.path
            set v076_rep to replace_direct_mount_fs(v076_parent_fs, v076_parent_path, v076_new_cur)
            if v076_rep.ok is no then
                give back {ok: no, fs: fs_echo_raw(v076_fs), reason: v076_rep.reason}
            end
            set v076_new_cur to v076_rep.fs
            set v076_i to v076_i - 1
        end
        if length(v076_detach) > 0 then
            set v076_root_det to []
            if is_list(v076_new_cur.detached) is yes then
                set v076_root_det to v076_new_cur.detached
            end
            for each v076_dm in v076_detach
                set v076_root_det to push(v076_root_det, v076_dm)
            end
            set v076_new_cur.detached to v076_root_det
        end
        if fs_valid(v076_new_cur) is no then
            give back {ok: no, fs: fs_echo_raw(v076_fs), reason: "bad_fs"}
        end
        give back {ok: yes, fs: fs_echo_new(v076_new_cur), path: v076_norm, reason: "ok"}
    end

    to resolve_mount(v077_fs, v077_path)
        if fs_valid(v077_fs) is no then
            give back {ok: no, mounted: no, fs: fs_echo_raw(v077_fs), rel_path: "", mount_path: "", reason: "bad_fs"}
        end
        set v077_prep to vfs_path_prepare(v077_fs, v077_path)
        if v077_prep.ok is no then
            give back {ok: no, mounted: no, fs: fs_echo_raw(v077_fs), rel_path: "", mount_path: "", reason: v077_prep.reason}
        end
        set v077_cur_fs to v077_fs
        set v077_cur_path to v077_prep.path
        set v077_mount_path to ""
        set v077_mounted to no
        set v077_depth to 0
        while v077_depth <= 8
            set v077_best to mount_find_longest(v077_cur_fs, v077_cur_path)
            if v077_best is nothing then
                set v077_cloned to fs_clone_raw(v077_cur_fs)
                if v077_cloned is nothing then
                    give back {ok: no, mounted: no, fs: fs_echo_raw(v077_fs), rel_path: "", mount_path: "", reason: "bad_fs"}
                end
                give back {ok: yes, mounted: v077_mounted, fs: v077_cloned, rel_path: v077_cur_path, mount_path: v077_mount_path, reason: "ok"}
            end
            set v077_mounted to yes
            set v077_best_path to v077_best.path
            set v077_best_fs to v077_best.fs
            set v077_bound_lk to lookup_access_allowed(walk_lookup(v077_cur_fs, v077_best_path), fs_caller_id(v077_cur_fs))
            if v077_bound_lk.ok is no then
                give back {ok: no, mounted: no, fs: fs_echo_raw(v077_fs), rel_path: "", mount_path: "", reason: v077_bound_lk.reason}
            end
            set v077_rel to "/"
            if v077_cur_path is not v077_best_path then
                if starts_with(v077_cur_path, v077_best_path + "/") is no then
                    give back {ok: no, mounted: no, fs: fs_echo_raw(v077_fs), rel_path: "", mount_path: "", reason: "bad_fs"}
                end
                set v077_rest_res to str_slice_checked(v077_cur_path, str_len(v077_best_path), str_len(v077_cur_path) - str_len(v077_best_path))
                if v077_rest_res.ok is no then
                    give back {ok: no, mounted: no, fs: fs_echo_raw(v077_fs), rel_path: "", mount_path: "", reason: "bad_fs"}
                end
                set v077_rel_prep to path_prepare(v077_rest_res.data)
                if v077_rel_prep.ok is no then
                    give back {ok: no, mounted: no, fs: fs_echo_raw(v077_fs), rel_path: "", mount_path: "", reason: v077_rel_prep.reason}
                end
                set v077_rel to v077_rel_prep.path
            end
            if v077_mount_path is "" then
                set v077_mount_path to v077_best_path
            else
                set v077_mount_path to v077_mount_path + v077_best_path
            end
            set v077_cur_fs to v077_best_fs
            set v077_cur_path to v077_rel
            set v077_depth to v077_depth + 1
        end
        give back {ok: no, mounted: no, fs: fs_echo_raw(v077_fs), rel_path: "", mount_path: "", reason: "bad_fs"}
    end

    to fs_lookup_any(v078_fs, v078_path)
        if fs_valid(v078_fs) is no then
            give back {ok: no, reason: "bad_fs", path: ""}
        end
        set v078_prep to vfs_path_prepare(v078_fs, v078_path)
        if v078_prep.ok is no then
            give back {ok: no, reason: v078_prep.reason, path: ""}
        end
        set v078_norm to v078_prep.path
        set v078_res to resolve_mount(v078_fs, v078_norm)
        if v078_res.ok is no then
            give back {ok: no, reason: v078_res.reason, path: v078_norm}
        end
        if v078_res.mounted then
            set v078_inner to walk_lookup(v078_res.fs, v078_res.rel_path)
            set v078_inner_ok to lookup_access_allowed(v078_inner, fs_caller_id(v078_res.fs))
            if v078_inner_ok.ok is no then
                give back {ok: no, reason: v078_inner_ok.reason, path: v078_norm}
            end
            give back {ok: yes, inode: v078_inner_ok.inode, path: v078_norm, mounted: yes, mount_path: v078_res.mount_path, reason: "ok"}
        end
        set v078_root_lk to lookup_access_allowed(walk_lookup(v078_fs, v078_norm), fs_caller_id(v078_fs))
        if v078_root_lk.ok is yes then
            give back v078_root_lk
        end
        give back {ok: no, reason: v078_root_lk.reason, path: v078_norm}
    end

    to ramfs_new()
        set v079_newfs to new_fs("ramfs")
        if is_record(v079_newfs) is no then
            give back nothing
        end
        set v079_newfs.fds to new_fd_table(MAX_FDS)
        give back v079_newfs
    end

    to tmpfs_new_with(v080_bytes_limit, v080_inode_limit)
        if valid_integer(v080_bytes_limit, 1, TMPFS_MAX_BYTES_LIMIT) is no then
            give back nothing
        end
        if valid_integer(v080_inode_limit, 1, TMPFS_MAX_INODES_LIMIT) is no then
            give back nothing
        end
        set v080_newfs to new_fs("tmpfs")
        if is_record(v080_newfs) is no then
            give back nothing
        end
        set v080_newfs.kind to "tmpfs"
        set v080_newfs.fds to new_fd_table(MAX_FDS)
        set v080_newfs.max_bytes to v080_bytes_limit
        set v080_newfs.max_inodes to v080_inode_limit
        set v080_newfs.bytes_used to 0
        set v080_newfs.bytes_peak to 0
        set v080_newfs.inodes_used to 1
        give back v080_newfs
    end

    to tmpfs_new()
        give back tmpfs_new_with(TMPFS_DEFAULT_MAX_BYTES, TMPFS_DEFAULT_MAX_INODES)
    end

    to tmpfs_default_max_bytes()
        give back TMPFS_DEFAULT_MAX_BYTES
    end

    to tmpfs_default_max_inodes()
        give back TMPFS_DEFAULT_MAX_INODES
    end

    to tmpfs_max_bytes_limit()
        give back TMPFS_MAX_BYTES_LIMIT
    end

    to tmpfs_max_inodes_limit()
        give back TMPFS_MAX_INODES_LIMIT
    end

    to tmpfs_max_io_bytes()
        give back TMPFS_MAX_IO_BYTES
    end

    to tmpfs_validate_max_blocks()
        give back TMPFS_VALIDATE_MAX_BLOCKS
    end

    to tmpfs_validate_max_depth()
        give back TMPFS_VALIDATE_MAX_DEPTH
    end

    to tmpfs_validate_max_radix()
        give back TMPFS_VALIDATE_MAX_RADIX
    end

    to tmpfs_max_copy_fs()
        give back MAX_COPY_FS
    end

    to tmpfs_validate_limits(vtl_blocks, vtl_depth, vtl_radix)
        if valid_integer(vtl_blocks, 0, TMPFS_VALIDATE_MAX_BLOCKS) is no then
            give back {ok: no, reason: "too_many_blocks"}
        end
        if valid_integer(vtl_depth, 0, TMPFS_VALIDATE_MAX_DEPTH) is no then
            give back {ok: no, reason: "too_deep"}
        end
        if valid_integer(vtl_radix, 0, TMPFS_VALIDATE_MAX_RADIX) is no then
            give back {ok: no, reason: "too_many_radix"}
        end
        give back {ok: yes, reason: "ok"}
    end

    to tmpfs_mount_with(v082_vfs, v082_path, v082_bytes_limit, v082_inode_limit)
        set v082_newfs to tmpfs_new_with(v082_bytes_limit, v082_inode_limit)
        give back fs_mount(v082_vfs, v082_path, v082_newfs)
    end

    to tmpfs_mount(v083_vfs, v083_path)
        set v083_newfs to tmpfs_new()
        give back fs_mount(v083_vfs, v083_path, v083_newfs)
    end

    to tmpfs_usage(v084_fs)
        if is_record(v084_fs) is no then
            give back {ok: no, reason: "not_tmpfs"}
        end
        if is_text(v084_fs.kind) is no then
            give back {ok: no, reason: "bad_fs"}
        end
        if v084_fs.kind is not "tmpfs" then
            give back {ok: no, reason: "not_tmpfs"}
        end
        if fs_valid(v084_fs) is no then
            give back {ok: no, reason: "bad_fs"}
        end
        give back {
            ok: yes,
            bytes_used: v084_fs.bytes_used,
            bytes_peak: v084_fs.bytes_peak,
            max_bytes: v084_fs.max_bytes,
            inodes_used: v084_fs.inodes_used,
            max_inodes: v084_fs.max_inodes,
            reason: "ok"
        }
    end

    to devfs_new()
        set v085_newfs to new_fs("devfs")
        if is_record(v085_newfs) is no then
            give back nothing
        end
        set v085_newfs.kind to "devfs"
        set v085_newfs.fds to new_fd_table(MAX_FDS)
        set v085_mk to fs_mkdir_p(v085_newfs, "/dev")
        if v085_mk.ok then
            set v085_newfs to v085_mk.fs
        end
        set v085_uart to fs_mkdev(v085_newfs, "/dev/uart", "uart", 438)
        if v085_uart.ok then
            set v085_newfs to v085_uart.fs
        end
        set v085_null_res to fs_mkdev(v085_newfs, "/dev/null", "null", 438)
        if v085_null_res.ok then
            set v085_newfs to v085_null_res.fs
        end
        give back v085_newfs
    end

    to tar_split_fields(v086_line)
        if is_text(v086_line) is no then
            give back []
        end
        set v086_cap_len to utf8_byte_len_capped(v086_line, TARFS_MAX_BLOB_BYTES)
        if v086_cap_len < 0 or v086_cap_len > TARFS_MAX_BLOB_BYTES then
            give back []
        end
        give back split(v086_line, ":")
    end

    to tar_line_name_data(v086l_line)
        if is_text(v086l_line) is no then
            give back {ok: no, name: "", data: "", reason: "malformed_line"}
        end
        set v086l_cap_len to utf8_byte_len_capped(v086l_line, TARFS_MAX_BLOB_BYTES)
        if v086l_cap_len < 0 then
            give back {ok: no, name: "", data: "", reason: "malformed_line"}
        end
        if v086l_cap_len > TARFS_MAX_BLOB_BYTES then
            give back {ok: no, name: "", data: "", reason: "too_large"}
        end
        set v086l_bytes to bytes_from_text(v086l_line)
        set v086l_total to length(v086l_bytes)
        if v086l_total > TARFS_MAX_BLOB_BYTES then
            give back {ok: no, name: "", data: "", reason: "too_large"}
        end
        set v086l_i to 0
        set v086l_colon to -1
        while v086l_i < v086l_total and v086l_colon < 0
            if v086l_bytes[v086l_i] is 58 then
                set v086l_colon to v086l_i
            else
                set v086l_i to v086l_i + 1
            end
        end
        if v086l_colon < 0 then
            give back {ok: no, name: "", data: "", reason: "malformed_line"}
        end
        set v086l_name to ""
        if v086l_colon > 0 then
            set v086l_name_res to str_slice_checked(v086l_line, 0, v086l_colon)
            if v086l_name_res.ok is no then
                give back {ok: no, name: "", data: "", reason: "malformed_line"}
            end
            set v086l_name to v086l_name_res.data
        end
        set v086l_data to ""
        if v086l_colon + 1 < v086l_total then
            set v086l_data_res to str_slice_checked(v086l_line, v086l_colon + 1, v086l_total - v086l_colon - 1)
            if v086l_data_res.ok is no then
                give back {ok: no, name: "", data: "", reason: "malformed_line"}
            end
            set v086l_data to v086l_data_res.data
        end
        give back {ok: yes, name: v086l_name, data: v086l_data, reason: "ok"}
    end

    to tarfs_import_with(v087_blob, v087_bytes_limit, v087_inode_limit)
        if valid_integer(v087_bytes_limit, 1, TMPFS_MAX_BYTES_LIMIT) is no or valid_integer(v087_inode_limit, 1, TMPFS_MAX_INODES_LIMIT) is no then
            set v087_badfs to new_fs("tarfs")
            if is_record(v087_badfs) is no then
                give back {ok: no, fs: nothing, errors: [], reason: "bad_limit"}
            end
            set v087_badfs.kind to "tarfs"
            set v087_badfs.fds to new_fd_table(MAX_FDS)
            set v087_badfs.import_ok to no
            set v087_badfs.ok to no
            set v087_badfs.reason to "bad_limit"
            set v087_badfs.import_error_count to 1
            set v087_errors to [{line: 0, name: "", reason: "bad_limit"}]
            set v087_badfs.import_errors to fs_errors_clone(v087_errors)
            set v087_badfs.errors to fs_errors_clone(v087_errors)
            set v087_badfs.error_count to 1
            set v087_errors to fs_errors_clone(v087_errors)
            give back {ok: no, fs: v087_badfs, errors: v087_errors, reason: "bad_limit"}
        end
        set v087_newfs to new_fs("tarfs")
        if is_record(v087_newfs) is no then
            give back {ok: no, fs: nothing, errors: [], reason: "bad_fs"}
        end
        set v087_newfs.kind to "tarfs"
        set v087_newfs.fds to new_fd_table(MAX_FDS)
        set v087_newfs.max_bytes to v087_bytes_limit
        set v087_newfs.max_inodes to v087_inode_limit
        set v087_errors to []
        set v087_first_reason to "ok"
        if is_text(v087_blob) is no then
            set v087_newfs.import_ok to no
            set v087_newfs.ok to no
            set v087_newfs.reason to "bad_blob"
            set v087_newfs.import_error_count to 1
            set v087_errors to push(v087_errors, {line: 0, name: "", reason: "bad_blob"})
            set v087_newfs.import_errors to fs_errors_clone(v087_errors)
            set v087_newfs.errors to fs_errors_clone(v087_errors)
            set v087_newfs.error_count to 1
            set v087_errors to fs_errors_clone(v087_errors)
            give back {ok: no, fs: v087_newfs, errors: v087_errors, reason: "bad_blob"}
        end
        set v087_max_blob to v087_bytes_limit + v087_inode_limit * (MAX_PATH + MAX_NAME + 8) + 1024
        if v087_max_blob > TARFS_MAX_BLOB_BYTES then
            set v087_max_blob to TARFS_MAX_BLOB_BYTES
        end
        set v087_too_big to no
        set v087_blob_cap to utf8_byte_len_capped(v087_blob, v087_max_blob)
        if v087_blob_cap < 0 then
            set v087_too_big to yes
        else if v087_blob_cap > v087_max_blob then
            set v087_too_big to yes
        else
            set v087_blob_bytes to bytes_from_text(v087_blob)
            if length(v087_blob_bytes) > v087_max_blob then
                set v087_too_big to yes
            else
                set v087_nl_count to 0
                for each v087_bb in v087_blob_bytes
                    if v087_bb is 10 then
                        set v087_nl_count to v087_nl_count + 1
                    end
                end
                if v087_nl_count + 1 > TARFS_MAX_IMPORT_LINES then
                    set v087_too_big to yes
                end
            end
        end
        if v087_too_big is yes then
            set v087_newfs.import_ok to no
            set v087_newfs.ok to no
            set v087_newfs.reason to "too_large"
            set v087_newfs.import_error_count to 1
            set v087_errors to [{line: 0, name: "", reason: "too_large"}]
            set v087_newfs.import_errors to fs_errors_clone(v087_errors)
            set v087_newfs.errors to fs_errors_clone(v087_errors)
            set v087_newfs.error_count to 1
            set v087_errors to fs_errors_clone(v087_errors)
            give back {ok: no, fs: v087_newfs, errors: v087_errors, reason: "too_large"}
        end
        set v087_lines to split(v087_blob, "\n")
        set v087_line_no to 1
        for each v087_line in v087_lines
            if length(v087_line) > 0 then
                set v087_before to v087_newfs
                set v087_err to ""
                set v087_name to ""
                set v087_parse to tar_line_name_data(v087_line)
                if v087_parse.ok is no then
                    set v087_err to v087_parse.reason
                else
                    set v087_name to v087_parse.name
                    set v087_data to v087_parse.data
                    set v087_path to normalize_path("/" + v087_name)
                    if v087_path is "" then
                        set v087_err to "bad_path"
                    else
                        set v087_parent to SimVfs.path_parent(v087_path)
                        if v087_parent is "" then
                            set v087_err to "bad_path"
                        else
                            set v087_mk to fs_mkdir_p(v087_newfs, v087_parent)
                            if v087_mk.ok is no then
                                set v087_err to v087_mk.reason
                            else
                                set v087_newfs to v087_mk.fs
                                set v087_wr to fs_write_file(v087_newfs, v087_path, v087_data, 292)
                                if v087_wr.ok is no then
                                    set v087_err to v087_wr.reason
                                else
                                    set v087_newfs to v087_wr.fs
                                end
                            end
                        end
                    end
                end
                if v087_err is not "" then
                    set v087_newfs to v087_before
                    set v087_errors to push(v087_errors, {line: v087_line_no, name: v087_name, reason: v087_err})
                    if v087_first_reason is "ok" then
                        set v087_first_reason to v087_err
                    end
                end
            end
            set v087_line_no to v087_line_no + 1
        end
        set v087_newfs.import_errors to fs_errors_clone(v087_errors)
        set v087_newfs.import_error_count to length(v087_errors)
        set v087_newfs.errors to fs_errors_clone(v087_errors)
        set v087_newfs.error_count to length(v087_errors)
        if length(v087_errors) > 0 then
            set v087_newfs.import_ok to no
            set v087_newfs.ok to no
            set v087_newfs.reason to v087_first_reason
        end
        set v087_out_ok to yes
        if length(v087_errors) > 0 then
            set v087_out_ok to no
        end
        set v087_errors to fs_errors_clone(v087_errors)
        give back {ok: v087_out_ok, fs: v087_newfs, errors: v087_errors, reason: v087_newfs.reason}
    end

    to tarfs_import(v087_blob)
        give back tarfs_import_with(v087_blob, TMPFS_MAX_BYTES_LIMIT, TMPFS_MAX_INODES_LIMIT)
    end

    to tarfs_new(v087_blob)
        set v087_import to tarfs_import(v087_blob)
        give back v087_import.fs
    end

    to vfs_new()
        set v088_newfs to new_fs("vfs")
        if is_record(v088_newfs) is no then
            give back nothing
        end
        set v088_newfs.fds to new_fd_table(MAX_FDS)
        set v088_mk_dev to fs_mkdir_p(v088_newfs, "/dev")
        if v088_mk_dev.ok is no then
            give back nothing
        end
        set v088_newfs to v088_mk_dev.fs
        set v088_mk_mnt to fs_mkdir_p(v088_newfs, "/mnt")
        if v088_mk_mnt.ok is no then
            give back nothing
        end
        set v088_newfs to v088_mk_mnt.fs
        give back v088_newfs
    end

    to vfs_mount(v089_vfs, v089_path, v089_fs)
        give back fs_mount(v089_vfs, v089_path, v089_fs)
    end

    to vfs_mkdir(v091_vfs, v091_path)
        if fs_valid(v091_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v091_vfs), reason: "bad_fs", path: ""}
        end
        set v091_prep to vfs_path_prepare(v091_vfs, v091_path)
        if v091_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v091_vfs), reason: v091_prep.reason, path: ""}
        end
        set v091_norm to v091_prep.path
        set v091_res to resolve_mount(v091_vfs, v091_norm)
        if v091_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v091_vfs), reason: v091_res.reason, path: v091_norm}
        end
        if v091_res.mounted then
            set v091_mk to fs_mkdir(v091_res.fs, v091_res.rel_path)
            if v091_mk.ok is no then
                give back {ok: no, fs: fs_echo_raw(v091_vfs), reason: v091_mk.reason, path: v091_norm}
            end
            set v091_upd to vfs_apply_mount_fs(v091_vfs, v091_res.mount_path, v091_mk.fs)
            if v091_upd.ok is no then
                give back {ok: no, fs: fs_echo_raw(v091_vfs), reason: v091_upd.reason, path: v091_norm}
            end
            give back {ok: yes, fs: v091_upd.fs, path: v091_norm, reason: "ok"}
        end
        give back fs_mkdir(v091_vfs, v091_norm)
    end

    to vfs_mkdir_p(v092_vfs, v092_path)
        if fs_valid(v092_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v092_vfs), reason: "bad_fs", path: ""}
        end
        set v092_prep to vfs_path_prepare(v092_vfs, v092_path)
        if v092_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v092_vfs), reason: v092_prep.reason, path: ""}
        end
        set v092_norm to v092_prep.path
        set v092_res to resolve_mount(v092_vfs, v092_norm)
        if v092_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v092_vfs), reason: v092_res.reason, path: v092_norm}
        end
        if v092_res.mounted then
            set v092_mk to fs_mkdir_p(v092_res.fs, v092_res.rel_path)
            if v092_mk.ok is no then
                give back {ok: no, fs: fs_echo_raw(v092_vfs), reason: v092_mk.reason, path: v092_norm}
            end
            set v092_upd to vfs_apply_mount_fs(v092_vfs, v092_res.mount_path, v092_mk.fs)
            if v092_upd.ok is no then
                give back {ok: no, fs: fs_echo_raw(v092_vfs), reason: v092_upd.reason, path: v092_norm}
            end
            give back {ok: yes, fs: v092_upd.fs, path: v092_norm, reason: "ok"}
        end
        give back fs_mkdir_p(v092_vfs, v092_norm)
    end

    to vfs_write_file(v093_vfs, v093_path, v093_data)
        if fs_valid(v093_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v093_vfs), reason: "bad_fs", path: ""}
        end
        set v093_prep to vfs_path_prepare(v093_vfs, v093_path)
        if v093_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v093_vfs), reason: v093_prep.reason, path: ""}
        end
        set v093_norm to v093_prep.path
        set v093_res to resolve_mount(v093_vfs, v093_norm)
        if v093_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v093_vfs), reason: v093_res.reason, path: v093_norm}
        end
        if v093_res.mounted then
            set v093_wr to fs_write_file(v093_res.fs, v093_res.rel_path, v093_data, 420)
            if v093_wr.ok is no then
                give back {ok: no, fs: fs_echo_raw(v093_vfs), reason: v093_wr.reason, path: v093_norm}
            end
            set v093_tbl to fd_update_inode_group(v093_vfs.fds, v093_res.fs.fs_id, v093_wr.inode.id, v093_wr.inode)
            if v093_tbl is nothing then
                give back {ok: no, fs: fs_echo_raw(v093_vfs), reason: "bad_fs", path: v093_norm}
            end
            set v093_cand to fs_clone_raw(v093_vfs)
            if v093_cand is nothing then
                give back {ok: no, fs: fs_echo_raw(v093_vfs), reason: "bad_fs", path: v093_norm}
            end
            set v093_cand.fds to v093_tbl
            set v093_upd to vfs_apply_mount_fs(v093_cand, v093_res.mount_path, v093_wr.fs)
            if v093_upd.ok is no then
                give back {ok: no, fs: fs_echo_raw(v093_vfs), reason: v093_upd.reason, path: v093_norm}
            end
            set v093_out_inode to inode_clone_subtree(v093_wr.inode)
            if v093_out_inode is nothing then
                give back {ok: no, fs: fs_echo_raw(v093_vfs), reason: "bad_fs", path: v093_norm}
            end
            give back {ok: yes, fs: v093_upd.fs, path: v093_norm, inode: v093_out_inode, reason: "ok"}
        end
        give back fs_write_file(v093_vfs, v093_norm, v093_data, 420)
    end

    to vfs_unlink(v094_vfs, v094_path)
        if fs_valid(v094_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v094_vfs), reason: "bad_fs", path: ""}
        end
        set v094_prep to vfs_path_prepare(v094_vfs, v094_path)
        if v094_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v094_vfs), reason: v094_prep.reason, path: ""}
        end
        set v094_norm to v094_prep.path
        set v094_res to resolve_mount(v094_vfs, v094_norm)
        if v094_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v094_vfs), reason: v094_res.reason, path: v094_norm}
        end
        if v094_res.mounted then
            set v094_keep to no
            set v094_lk to walk_lookup(v094_res.fs, v094_res.rel_path)
            if v094_lk.ok is yes then
                set v094_keep to fd_references_inode(v094_vfs.fds, v094_res.fs.fs_id, v094_lk.inode.id)
            end
            set v094_rm to fs_unlink_with(v094_res.fs, v094_res.rel_path, v094_keep)
            if v094_rm.ok is no then
                give back {ok: no, fs: fs_echo_raw(v094_vfs), reason: v094_rm.reason, path: v094_norm}
            end
            if v094_keep is yes then
                set v094_rmfs to v094_rm.fs
                set v094_rmfs.external_refs to external_refs_update(v094_rmfs.external_refs, v094_lk.inode.id, inode_storage_bytes(v094_lk.inode))
                set v094_rmfs.external_ref_ok to yes
                set v094_rm.fs to v094_rmfs
            end
            set v094_upd to vfs_apply_mount_fs(v094_vfs, v094_res.mount_path, v094_rm.fs)
            if v094_upd.ok is no then
                give back {ok: no, fs: fs_echo_raw(v094_vfs), reason: v094_upd.reason, path: v094_norm}
            end
            give back {ok: yes, fs: v094_upd.fs, path: v094_norm, reason: "ok"}
        end
        give back fs_unlink(v094_vfs, v094_norm)
    end

    to vfs_mkdev(v095_vfs, v095_path, v095_target)
        if fs_valid(v095_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v095_vfs), reason: "bad_fs", path: ""}
        end
        set v095_prep to vfs_path_prepare(v095_vfs, v095_path)
        if v095_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v095_vfs), reason: v095_prep.reason, path: ""}
        end
        set v095_norm to v095_prep.path
        set v095_res to resolve_mount(v095_vfs, v095_norm)
        if v095_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v095_vfs), reason: v095_res.reason, path: v095_norm}
        end
        if v095_res.mounted then
            set v095_mk to fs_mkdev(v095_res.fs, v095_res.rel_path, v095_target, 438)
            if v095_mk.ok is no then
                give back {ok: no, fs: fs_echo_raw(v095_vfs), reason: v095_mk.reason, path: v095_norm}
            end
            set v095_upd to vfs_apply_mount_fs(v095_vfs, v095_res.mount_path, v095_mk.fs)
            if v095_upd.ok is no then
                give back {ok: no, fs: fs_echo_raw(v095_vfs), reason: v095_upd.reason, path: v095_norm}
            end
            set v095_out_inode to inode_clone_subtree(v095_mk.inode)
            if v095_out_inode is nothing then
                give back {ok: no, fs: fs_echo_raw(v095_vfs), reason: "bad_fs", path: v095_norm}
            end
            give back {ok: yes, fs: v095_upd.fs, path: v095_norm, inode: v095_out_inode, reason: "ok"}
        end
        give back fs_mkdev(v095_vfs, v095_norm, v095_target, 438)
    end

    to vfs_read_file(v096_vfs, v096_path)
        if fs_valid(v096_vfs) is no then
            give back {ok: no, reason: "bad_fs", path: ""}
        end
        set v096_prep to vfs_path_prepare(v096_vfs, v096_path)
        if v096_prep.ok is no then
            give back {ok: no, reason: v096_prep.reason, path: ""}
        end
        set v096_norm to v096_prep.path
        set v096_res to resolve_mount(v096_vfs, v096_norm)
        if v096_res.ok is no then
            give back {ok: no, reason: v096_res.reason, path: v096_norm}
        end
        if v096_res.mounted then
            give back fs_read_file(v096_res.fs, v096_res.rel_path)
        end
        give back fs_read_file(v096_vfs, v096_norm)
    end

    to vfs_lookup(v097_vfs, v097_path)
        give back fs_lookup_any(v097_vfs, v097_path)
    end

    to vfs_list(v098_vfs, v098_path)
        if fs_valid(v098_vfs) is no then
            give back {ok: no, reason: "bad_fs", entries: []}
        end
        set v098_prep to vfs_path_prepare(v098_vfs, v098_path)
        if v098_prep.ok is no then
            give back {ok: no, reason: v098_prep.reason, entries: []}
        end
        set v098_norm to v098_prep.path
        set v098_res to resolve_mount(v098_vfs, v098_norm)
        if v098_res.ok is no then
            give back {ok: no, reason: v098_res.reason, entries: []}
        end
        if v098_res.mounted then
            give back fs_list(v098_res.fs, v098_res.rel_path)
        end
        give back fs_list(v098_vfs, v098_norm)
    end

    to vfs_open(v099_vfs, v099_path, v099_flags)
        if fs_valid(v099_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: "bad_fs", path: ""}
        end
        set v099_prep to vfs_path_prepare(v099_vfs, v099_path)
        if v099_prep.ok is no then
            give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: v099_prep.reason, path: ""}
        end
        if flags_valid(v099_flags) is no then
            give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: "bad_flags", path: v099_prep.path}
        end
        set v099_norm to v099_prep.path
        set v099_res to resolve_mount(v099_vfs, v099_norm)
        if v099_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: v099_res.reason, path: v099_norm}
        end
        if v099_res.mounted then
            set v099_lookup to walk_lookup(v099_res.fs, v099_res.rel_path)
            if v099_lookup.ok is no then
                give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: v099_lookup.reason, path: v099_norm}
            end
            set v099_inode to v099_lookup.inode
            if v099_inode.kind is "dir" then
                give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: "is_dir", path: v099_norm}
            end
            set v099_access_res to inode_access_allowed(v099_inode, v099_flags, fs_caller_id(v099_res.fs))
            if v099_access_res.ok is no then
                give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: v099_access_res.reason, path: v099_norm}
            end
            set v099_alloc to fd_alloc(v099_vfs.fds, v099_norm, v099_flags)
            if v099_alloc.ok is no then
                give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: v099_alloc.reason, path: v099_norm}
            end
            set v099_inode_clone to inode_clone_subtree(v099_inode)
            if v099_inode_clone is nothing then
                give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: "bad_fs", path: v099_norm}
            end
            set v099_entry to fd_entry_make(v099_alloc.fd, v099_norm, v099_flags, 0, v099_inode_clone, v099_res.fs.fs_id, v099_res.mount_path, yes, v099_res.rel_path)
            if v099_entry is nothing then
                give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: "bad_fs", path: v099_norm}
            end
            set v099_newtable to fd_update_entry(v099_alloc.table, v099_alloc.fd, v099_entry)
            if v099_newtable is nothing then
                give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: "bad_fs", path: v099_norm}
            end
            set v099_newtable.open_count to v099_newtable.open_count + 1
            set v099_newvfs to fs_clone_raw(v099_vfs)
            if v099_newvfs is nothing then
                give back {ok: no, fs: fs_echo_raw(v099_vfs), reason: "bad_fs", path: v099_norm}
            end
            set v099_newvfs.fds to v099_newtable
            set v099_newvfs.stat_opens to v099_newvfs.stat_opens + 1
            give back {ok: yes, fs: fs_echo_new(v099_newvfs), fd: v099_alloc.fd, path: v099_norm, reason: "ok"}
        end
        give back fs_open(v099_vfs, v099_norm, v099_flags)
    end

    to find_mount_by_path(v101_vfs, v101_mount_path)
        if is_record(v101_vfs) is no then
            give back nothing
        end
        if is_list(v101_vfs.mounts) is no then
            give back nothing
        end
        set v101_cur_fs to v101_vfs
        set v101_rem to v101_mount_path
        set v101_depth to 0
        while v101_depth <= 8
            set v101_best to mount_find_longest(v101_cur_fs, v101_rem)
            if v101_best is nothing then
                give back nothing
            end
            set v101_best_path to v101_best.path
            set v101_best_fs to v101_best.fs
            if v101_rem is v101_best_path then
                set v101_cloned to fs_clone_raw(v101_best_fs)
                if v101_cloned is nothing then
                    give back nothing
                end
                give back {path: v101_mount_path, fs: v101_cloned}
            end
            if starts_with(v101_rem, v101_best_path + "/") is no then
                give back nothing
            end
            set v101_suffix_res to str_slice_checked(v101_rem, str_len(v101_best_path), str_len(v101_rem) - str_len(v101_best_path))
            if v101_suffix_res.ok is no or v101_suffix_res.data is "" then
                give back nothing
            end
            set v101_suffix to v101_suffix_res.data
            set v101_cur_fs to v101_best_fs
            set v101_rem to v101_suffix
            set v101_depth to v101_depth + 1
        end
        give back nothing
    end

    to mounted_linked_inode(v102_mount_fs, v102_entry)
        if v102_entry.inode is nothing then
            give back nothing
        end
        if v102_mount_fs.fs_id is not v102_entry.fs_id then
            give back v102_entry.inode
        end
        set v102_lookup to tree_lookup_unchecked(v102_mount_fs, v102_entry.rel_path)
        if v102_lookup.ok is yes then
            if v102_lookup.inode.id is v102_entry.inode.id then
                give back v102_lookup.inode
            end
        end
        give back v102_entry.inode
    end

    to mounted_inode_linked(v103_mount_fs, v103_entry)
        if v103_entry.inode is nothing then
            give back no
        end
        if v103_mount_fs.fs_id is not v103_entry.fs_id then
            give back no
        end
        set v103_lookup to tree_lookup_unchecked(v103_mount_fs, v103_entry.rel_path)
        if v103_lookup.ok is no then
            give back no
        end
        if v103_lookup.inode.id is v103_entry.inode.id then
            give back yes
        end
        give back no
    end

    to vfs_external_detached_any(v120_table, v120_fs)
        if is_record(v120_table) is no or is_record(v120_fs) is no then
            give back no
        end
        if is_list(v120_table.slots) is no then
            give back no
        end
        if is_record(v120_fs.root) is no then
            give back no
        end
        for each v120_slot in v120_table.slots
            if v120_slot is not nothing then
                if is_record(v120_slot) is yes and v120_slot.open is yes then
                    if v120_slot.inode is not nothing and is_record(v120_slot.inode) is yes then
                        if v120_slot.fs_id is v120_fs.fs_id then
                            if tree_contains_id(v120_fs.root, v120_slot.inode.id) is no then
                                give back yes
                            end
                        end
                    end
                end
            end
        end
        give back no
    end

    to vfs_close(v100_vfs, v100_fd)
        if fs_valid(v100_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: "bad_fs"}
        end
        set v100_got to fd_get(v100_vfs.fds, v100_fd)
        if v100_got.ok is no then
            give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_got.reason}
        end
        set v100_entry to v100_got.entry
        if v100_entry.mounted is no then
            give back fs_close(v100_vfs, v100_fd)
        end
        set v100_closed to fd_close(v100_vfs.fds, v100_fd)
        if v100_closed.ok is no then
            give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_closed.reason}
        end
        set v100_newvfs to fs_clone_raw(v100_vfs)
        if v100_newvfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: "bad_fs"}
        end
        set v100_newvfs.fds to v100_closed.table
        set v100_newvfs.stat_closes to v100_newvfs.stat_closes + 1
        set v100_m to find_mount_by_path(v100_newvfs, v100_entry.mount_path)
        if v100_m is not nothing and v100_entry.inode is not nothing and v100_m.fs.fs_id is v100_entry.fs_id then
            set v100_linked to mounted_inode_linked(v100_m.fs, v100_entry)
            if v100_linked is no then
                if fd_references_inode(v100_closed.table, v100_entry.fs_id, v100_entry.inode.id) is no and fd_references_inode(v100_m.fs.fds, v100_entry.fs_id, v100_entry.inode.id) is no then
                    set v100_acct_w to tmpfs_apply_write(v100_m.fs, inode_storage_bytes(v100_entry.inode), 0)
                    if v100_acct_w.ok is no then
                        give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_acct_w.reason}
                    end
                    set v100_acct_i to tmpfs_apply_inode(v100_acct_w.fs, -1)
                    if v100_acct_i.ok is no then
                        give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_acct_i.reason}
                    end
                    set v100_acct_fs to v100_acct_i.fs
                    set v100_acct_fs.external_refs to external_refs_remove(v100_acct_fs.external_refs, v100_entry.inode.id)
                    if length(v100_acct_fs.external_refs) > 0 then
                        set v100_acct_fs.external_ref_ok to yes
                    else
                        set v100_acct_fs.external_ref_ok to no
                    end
                    set v100_upd to vfs_apply_mount_fs(v100_newvfs, v100_entry.mount_path, v100_acct_fs)
                    if v100_upd.ok is no then
                        give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_upd.reason}
                    end
                    set v100_newvfs to v100_upd.fs
                else
                    set v100_keep_fs to v100_m.fs
                    if external_refs_has(v100_keep_fs.external_refs, v100_entry.inode.id) is yes then
                        set v100_keep_fs.external_refs to external_refs_update(v100_keep_fs.external_refs, v100_entry.inode.id, inode_storage_bytes(v100_entry.inode))
                        set v100_keep_fs.external_ref_ok to yes
                    else
                        set v100_keep_fs.external_ref_ok to no
                    end
                    set v100_upd2 to vfs_apply_mount_fs(v100_newvfs, v100_entry.mount_path, v100_keep_fs)
                    if v100_upd2.ok is no then
                        give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_upd2.reason}
                    end
                    set v100_newvfs to v100_upd2.fs
                end
            end
        else
            set v100_detfs to vfs_find_detached_by_id(v100_newvfs, v100_entry.fs_id)
            if v100_detfs is not nothing and v100_entry.inode is not nothing then
                set v100_detlinked to mounted_inode_linked(v100_detfs, v100_entry)
                if v100_detlinked is no then
                    if fd_references_inode(v100_closed.table, v100_entry.fs_id, v100_entry.inode.id) is no and fd_references_inode(v100_detfs.fds, v100_entry.fs_id, v100_entry.inode.id) is no then
                        set v100_dw to tmpfs_apply_write(v100_detfs, inode_storage_bytes(v100_entry.inode), 0)
                        if v100_dw.ok is no then
                            give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_dw.reason}
                        end
                        set v100_di to tmpfs_apply_inode(v100_dw.fs, -1)
                        if v100_di.ok is no then
                            give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_di.reason}
                        end
                        set v100_dacct to v100_di.fs
                        set v100_dacct.external_refs to external_refs_remove(v100_dacct.external_refs, v100_entry.inode.id)
                        if length(v100_dacct.external_refs) > 0 then
                            set v100_dacct.external_ref_ok to yes
                        else
                            set v100_dacct.external_ref_ok to no
                        end
                        set v100_dupd to vfs_update_detached_fs(v100_newvfs, v100_entry.fs_id, v100_dacct)
                        if v100_dupd.ok is no then
                            give back {ok: no, fs: fs_echo_raw(v100_vfs), reason: v100_dupd.reason}
                        end
                        set v100_newvfs to v100_dupd.fs
                    end
                end
            end
        end
        set v100_newvfs to vfs_prune_detached(v100_newvfs)
        give back {ok: yes, fs: fs_echo_new(v100_newvfs), reason: "ok"}
    end

    to vfs_read_fd(v104_vfs, v104_fd, v104_length)
        if fs_valid(v104_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v104_vfs), reason: "bad_fs"}
        end
        set v104_got to fd_get(v104_vfs.fds, v104_fd)
        if v104_got.ok is no then
            give back {ok: no, fs: fs_echo_raw(v104_vfs), reason: v104_got.reason}
        end
        if valid_integer(v104_length, 0, MAX_FILE_BYTES) is no then
            give back {ok: no, fs: fs_echo_raw(v104_vfs), reason: "bad_length"}
        end
        set v104_entry to v104_got.entry
        if v104_entry.mounted is no then
            give back fs_read_fd(v104_vfs, v104_fd, v104_length)
        end
        if v104_entry.inode is nothing then
            give back {ok: no, fs: fs_echo_raw(v104_vfs), reason: "bad_fd"}
        end
        set v104_m to find_mount_by_path(v104_vfs, v104_entry.mount_path)
        set v104_inode to v104_entry.inode
        if v104_m is not nothing and v104_m.fs.fs_id is v104_entry.fs_id then
            set v104_inode to mounted_linked_inode(v104_m.fs, v104_entry)
        else
            set v104_detfs to vfs_find_detached_by_id(v104_vfs, v104_entry.fs_id)
            if v104_detfs is not nothing then
                set v104_inode to mounted_linked_inode(v104_detfs, v104_entry)
            end
        end
        set v104_read_res to fd_read_inode(v104_inode, v104_entry.flags, v104_entry.offset, v104_length, fs_caller_id(v104_vfs))
        if v104_read_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v104_vfs), reason: v104_read_res.reason}
        end
        set v104_new_entry to fd_entry_make(v104_entry.fd, v104_entry.path, v104_entry.flags, v104_read_res.offset, v104_inode, v104_entry.fs_id, v104_entry.mount_path, v104_entry.mounted, v104_entry.rel_path)
        if v104_new_entry is nothing then
            give back {ok: no, fs: fs_echo_raw(v104_vfs), reason: "bad_fs"}
        end
        set v104_newtable to fd_update_entry(v104_vfs.fds, v104_fd, v104_new_entry)
        if v104_newtable is nothing then
            give back {ok: no, fs: fs_echo_raw(v104_vfs), reason: "bad_fs"}
        end
        set v104_newvfs to fs_clone_raw(v104_vfs)
        if v104_newvfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v104_vfs), reason: "bad_fs"}
        end
        set v104_newvfs.fds to v104_newtable
        set v104_newvfs.stat_reads to v104_newvfs.stat_reads + 1
        give back {ok: yes, fs: fs_echo_new(v104_newvfs), data: v104_read_res.data, eof: v104_read_res.eof, read: v104_read_res.take, offset: v104_read_res.offset, reason: "ok"}
    end

    to vfs_write_fd(v105_vfs, v105_fd, v105_data)
        if fs_valid(v105_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_fs"}
        end
        set v105_got to fd_get(v105_vfs.fds, v105_fd)
        if v105_got.ok is no then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: v105_got.reason}
        end
        set v105_entry to v105_got.entry
        if is_text(v105_data) is no then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_data"}
        end
        set v105_cap_len to utf8_byte_len_capped(v105_data, TMPFS_MAX_IO_BYTES)
        if v105_cap_len < 0 then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_data"}
        end
        if v105_cap_len > TMPFS_MAX_IO_BYTES then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "too_large"}
        end
        if valid_file_data(v105_data) is no then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_data"}
        end
        if v105_entry.mounted is no then
            give back fs_write_fd(v105_vfs, v105_fd, v105_data)
        end
        if v105_entry.inode is nothing then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_fd"}
        end
        set v105_m to find_mount_by_path(v105_vfs, v105_entry.mount_path)
        set v105_target_fs to nothing
        set v105_inode to v105_entry.inode
        set v105_linked to no
        set v105_used_mount_fs to no
        set v105_detached to no
        if v105_m is not nothing and v105_m.fs.fs_id is v105_entry.fs_id then
            set v105_target_fs to v105_m.fs
            set v105_used_mount_fs to yes
            set v105_linked to mounted_inode_linked(v105_m.fs, v105_entry)
            if v105_linked is yes then
                set v105_inode to mounted_linked_inode(v105_m.fs, v105_entry)
            end
        else
            set v105_detfs to vfs_find_detached_by_id(v105_vfs, v105_entry.fs_id)
            if v105_detfs is nothing then
                give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_fd"}
            end
            set v105_target_fs to v105_detfs
            set v105_used_mount_fs to yes
            set v105_detached to yes
            set v105_linked to mounted_inode_linked(v105_detfs, v105_entry)
            if v105_linked is yes then
                set v105_inode to mounted_linked_inode(v105_detfs, v105_entry)
            end
        end
        set v105_write_res to fd_write_inode(v105_target_fs, v105_inode, v105_entry.flags, v105_entry.offset, v105_data, v105_entry.rel_path, v105_linked, v105_used_mount_fs, fs_caller_id(v105_vfs))
        if v105_write_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: v105_write_res.reason}
        end
        set v105_new_entry to fd_entry_make(v105_entry.fd, v105_entry.path, v105_entry.flags, v105_write_res.offset, v105_write_res.inode, v105_entry.fs_id, v105_entry.mount_path, v105_entry.mounted, v105_entry.rel_path)
        if v105_new_entry is nothing then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_fs"}
        end
        set v105_table0 to fd_update_inode_group(v105_vfs.fds, v105_entry.fs_id, v105_entry.inode.id, v105_write_res.inode)
        if v105_table0 is nothing then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_fs"}
        end
        set v105_newtable to fd_update_entry(v105_table0, v105_fd, v105_new_entry)
        if v105_newtable is nothing then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_fs"}
        end
        set v105_cand to fs_clone_raw(v105_vfs)
        if v105_cand is nothing then
            give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: "bad_fs"}
        end
        set v105_cand.fds to v105_newtable
        set v105_newvfs to v105_cand
        if v105_used_mount_fs is yes then
            set v105_updated_fs to v105_write_res.fs
            if v105_linked is no then
                if external_refs_has(v105_updated_fs.external_refs, v105_entry.inode.id) is yes then
                    set v105_updated_fs.external_refs to external_refs_update(v105_updated_fs.external_refs, v105_entry.inode.id, inode_storage_bytes(v105_write_res.inode))
                    set v105_updated_fs.external_ref_ok to yes
                end
            end
            if v105_detached is yes then
                set v105_upd to vfs_update_detached_fs(v105_cand, v105_entry.fs_id, v105_updated_fs)
            else
                set v105_upd to vfs_apply_mount_fs(v105_cand, v105_entry.mount_path, v105_updated_fs)
            end
            if v105_upd.ok is no then
                give back {ok: no, fs: fs_echo_raw(v105_vfs), reason: v105_upd.reason}
            end
            set v105_newvfs to v105_upd.fs
        end
        set v105_newvfs.stat_writes to v105_newvfs.stat_writes + 1
        give back {ok: yes, fs: fs_echo_new(v105_newvfs), size: v105_write_res.size, written: v105_write_res.written, offset: v105_write_res.offset, inode: v105_write_res.inode, reason: "ok"}
    end

    to fs_seek(v148_fs, v148_fd, v148_offset)
        if fs_valid(v148_fs) is no then
            give back {ok: no, fs: fs_echo_raw(v148_fs), reason: "bad_fs"}
        end
        set v148_res to fd_set_offset(v148_fs.fds, v148_fd, v148_offset)
        if v148_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v148_fs), reason: v148_res.reason}
        end
        set v148_newfs to fs_clone_raw(v148_fs)
        if v148_newfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v148_fs), reason: "bad_fs"}
        end
        set v148_newfs.fds to v148_res.table
        give back {ok: yes, fs: fs_echo_new(v148_newfs), fd: v148_fd, offset: v148_offset, reason: "ok"}
    end

    to vfs_seek(v149_vfs, v149_fd, v149_offset)
        if fs_valid(v149_vfs) is no then
            give back {ok: no, fs: fs_echo_raw(v149_vfs), reason: "bad_fs"}
        end
        set v149_res to fd_set_offset(v149_vfs.fds, v149_fd, v149_offset)
        if v149_res.ok is no then
            give back {ok: no, fs: fs_echo_raw(v149_vfs), reason: v149_res.reason}
        end
        set v149_newvfs to fs_clone_raw(v149_vfs)
        if v149_newvfs is nothing then
            give back {ok: no, fs: fs_echo_raw(v149_vfs), reason: "bad_fs"}
        end
        set v149_newvfs.fds to v149_res.table
        give back {ok: yes, fs: fs_echo_new(v149_newvfs), fd: v149_fd, offset: v149_offset, reason: "ok"}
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

    to fs_mounted(v109_vfs, v109_path)
        set v109_prep to vfs_path_prepare(v109_vfs, v109_path)
        if v109_prep.ok is no then
            give back no
        end
        set v109_res to resolve_mount(v109_vfs, v109_prep.path)
        if v109_res.ok is no then
            give back no
        end
        give back v109_res.mounted
    end

    to fs_stat(v110_vfs, v110_path)
        set v110_res to vfs_lookup(v110_vfs, v110_path)
        if v110_res.ok is no then
            give back {ok: no, reason: v110_res.reason}
        end
        set v110_inode to v110_res.inode
        give back {ok: yes, kind: v110_inode.kind, name: v110_inode.name, size: v110_inode.size, mode: v110_inode.mode, reason: "ok"}
    end

    to vfs_stat(v111_vfs, v111_path)
        give back fs_stat(v111_vfs, v111_path)
    end

    export is_finite_number, is_whole_number, list_set, clamp_nonneg, str_len, str_slice, str_slice_checked, starts_with, path_is_abs, normalize_path, path_join, path_parent, path_basename, path_parts, vfs_path_prepare, vfs_lookup_norm_raw, vfs_mount_boundary, mount_find_longest, external_refs_update, external_refs_remove, inode_is_dir, inode_is_file, inode_is_dev, fs_root, fs_valid_depth, valid_mount_depth, open_ref_has_id, open_ref_has_id_size, new_fs_with_id, vfs_collect_open_fs_ids, dir_has_child, fs_lookup, fs_mkdir_p, fs_mkdir, fs_write_file, fs_create_file, fs_chown, fs_set_caller, fs_mkdev, fs_read_file, fs_unlink, fs_list, new_fd_table, flags_valid, fd_alloc, fd_get, fd_close, fd_set_offset, fd_read_inode, fd_write_inode, fs_open, fs_close, fs_read_fd, fs_write_fd, fs_mount, resolve_mount, vfs_update_mount_fs, ramfs_new, tmpfs_new_with, tmpfs_new, tmpfs_default_max_bytes, tmpfs_default_max_inodes, tmpfs_max_bytes_limit, tmpfs_max_inodes_limit, tmpfs_max_io_bytes, tmpfs_validate_max_blocks, tmpfs_validate_max_depth, tmpfs_validate_max_radix, tmpfs_max_copy_fs, tmpfs_validate_limits, tmpfs_mount_with, tmpfs_mount, tmpfs_usage, devfs_new, tarfs_new, tarfs_import, tarfs_import_with, fs_valid, fs_clone, inode_clone, inode_clone_depth, extent_clone, blocks_write, blocks_edit_check, blocks_valid, path_bytes_valid, utf8_bytes_valid_any, vfs_new, vfs_mount, vfs_mkdir, vfs_mkdir_p, vfs_write_file, vfs_unlink, vfs_mkdev, vfs_read_file, vfs_lookup, vfs_list, vfs_open, vfs_close, vfs_read_fd, vfs_write_fd, fs_seek, vfs_seek, make_vfs, vfs_new_default, make_vfs_default, fs_mounted, fs_stat, vfs_stat, blocks_read_bytes, byte_slice, byte_slice_checked, byte_slice_chunked, byte_slice_chunked_checked, bytes_splice, fd_entry_make, fd_table_clone, fd_update_entry, fd_update_inode_group, fs_collect_ids, fs_echo, fs_errors_clone, fs_lookup_any, fs_set_inode, mount_clone_depth, path_codepoint_allowed, tar_split_fields, tree_contains_id, vfs_update_mount_fs_raw, zero_bytes, utf8_byte_len_capped, vfs_fd_references_fs_id, vfs_find_detached_by_id, vfs_update_detached_fs, vfs_prune_detached
end
