_start:
    li   a0, 0x0
    li   a1, 0x0
    add  a2, a0, a1
    # test 1: add 0x0, 0x0
    li   t6, 0x0
    li   gp, 1
    beq  a2, t6, ok_1
    j    fail
ok_1:
    li   a0, 0x2
    li   a1, 0x0
    add  a2, a0, a1
    # test 2: add 0x2, 0x0
    li   t6, 0x2
    li   gp, 2
    beq  a2, t6, ok_2
    j    fail
ok_2:
    li   a0, 0x80000000
    li   a1, 0x0
    add  a2, a0, a1
    # test 3: add 0x80000000, 0x0
    li   t6, 0x80000000
    li   gp, 3
    beq  a2, t6, ok_3
    j    fail
ok_3:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    add  a2, a0, a1
    # test 4: add 0x2265b1f5, 0x91b7584a
    li   t6, 0xb41d0a3f
    li   gp, 4
    beq  a2, t6, ok_4
    j    fail
ok_4:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    add  a2, a0, a1
    # test 5: add 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0x41a344bf
    li   gp, 5
    beq  a2, t6, ok_5
    j    fail
ok_5:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    add  a2, a0, a1
    # test 6: add 0x18072e8c, 0x7ce42c82
    li   t6, 0x94eb5b0e
    li   gp, 6
    beq  a2, t6, ok_6
    j    fail
ok_6:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    add  a2, a0, a1
    # test 7: add 0xc324c985, 0xc4647159
    li   t6, 0x87893ade
    li   gp, 7
    beq  a2, t6, ok_7
    j    fail
ok_7:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    add  a2, a0, a1
    # test 8: add 0x3a902931, 0x9755d4c1
    li   t6, 0xd1e5fdf2
    li   gp, 8
    beq  a2, t6, ok_8
    j    fail
ok_8:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    add  a2, a0, a1
    # test 9: add 0x6839eb9, 0xa648a7dd
    li   t6, 0xaccc4696
    li   gp, 9
    beq  a2, t6, ok_9
    j    fail
ok_9:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    add  a2, a0, a1
    # test 10: add 0x37730edf, 0xf8130c42
    li   t6, 0x2f861b21
    li   gp, 10
    beq  a2, t6, ok_10
    j    fail
ok_10:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    add  a2, a0, a1
    # test 11: add 0x701966a0, 0xf06d3fef
    li   t6, 0x6086a68f
    li   gp, 11
    beq  a2, t6, ok_11
    j    fail
ok_11:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    add  a2, a0, a1
    # test 12: add 0x380208a9, 0xc2cd789a
    li   t6, 0xfacf8143
    li   gp, 12
    beq  a2, t6, ok_12
    j    fail
ok_12:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    add  a2, a0, a1
    # test 13: add 0xd66b829e, 0xea90a8f0
    li   t6, 0xc0fc2b8e
    li   gp, 13
    beq  a2, t6, ok_13
    j    fail
ok_13:
    li   a0, 0x0
    li   a1, 0x0
    sub  a2, a0, a1
    # test 14: sub 0x0, 0x0
    li   t6, 0x0
    li   gp, 14
    beq  a2, t6, ok_14
    j    fail
ok_14:
    li   a0, 0x2
    li   a1, 0x0
    sub  a2, a0, a1
    # test 15: sub 0x2, 0x0
    li   t6, 0x2
    li   gp, 15
    beq  a2, t6, ok_15
    j    fail
ok_15:
    li   a0, 0x80000000
    li   a1, 0x0
    sub  a2, a0, a1
    # test 16: sub 0x80000000, 0x0
    li   t6, 0x80000000
    li   gp, 16
    beq  a2, t6, ok_16
    j    fail
ok_16:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    sub  a2, a0, a1
    # test 17: sub 0x2265b1f5, 0x91b7584a
    li   t6, 0x90ae59ab
    li   gp, 17
    beq  a2, t6, ok_17
    j    fail
ok_17:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    sub  a2, a0, a1
    # test 18: sub 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0xbc066637
    li   gp, 18
    beq  a2, t6, ok_18
    j    fail
ok_18:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    sub  a2, a0, a1
    # test 19: sub 0x18072e8c, 0x7ce42c82
    li   t6, 0x9b23020a
    li   gp, 19
    beq  a2, t6, ok_19
    j    fail
ok_19:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    sub  a2, a0, a1
    # test 20: sub 0xc324c985, 0xc4647159
    li   t6, 0xfec0582c
    li   gp, 20
    beq  a2, t6, ok_20
    j    fail
ok_20:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    sub  a2, a0, a1
    # test 21: sub 0x3a902931, 0x9755d4c1
    li   t6, 0xa33a5470
    li   gp, 21
    beq  a2, t6, ok_21
    j    fail
ok_21:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    sub  a2, a0, a1
    # test 22: sub 0x6839eb9, 0xa648a7dd
    li   t6, 0x603af6dc
    li   gp, 22
    beq  a2, t6, ok_22
    j    fail
ok_22:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    sub  a2, a0, a1
    # test 23: sub 0x37730edf, 0xf8130c42
    li   t6, 0x3f60029d
    li   gp, 23
    beq  a2, t6, ok_23
    j    fail
ok_23:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    sub  a2, a0, a1
    # test 24: sub 0x701966a0, 0xf06d3fef
    li   t6, 0x7fac26b1
    li   gp, 24
    beq  a2, t6, ok_24
    j    fail
ok_24:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    sub  a2, a0, a1
    # test 25: sub 0x380208a9, 0xc2cd789a
    li   t6, 0x7534900f
    li   gp, 25
    beq  a2, t6, ok_25
    j    fail
ok_25:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    sub  a2, a0, a1
    # test 26: sub 0xd66b829e, 0xea90a8f0
    li   t6, 0xebdad9ae
    li   gp, 26
    beq  a2, t6, ok_26
    j    fail
ok_26:
    li   a0, 0x0
    li   a1, 0x0
    sll  a2, a0, a1
    # test 27: sll 0x0, 0x0
    li   t6, 0x0
    li   gp, 27
    beq  a2, t6, ok_27
    j    fail
ok_27:
    li   a0, 0x2
    li   a1, 0x0
    sll  a2, a0, a1
    # test 28: sll 0x2, 0x0
    li   t6, 0x2
    li   gp, 28
    beq  a2, t6, ok_28
    j    fail
ok_28:
    li   a0, 0x80000000
    li   a1, 0x0
    sll  a2, a0, a1
    # test 29: sll 0x80000000, 0x0
    li   t6, 0x80000000
    li   gp, 29
    beq  a2, t6, ok_29
    j    fail
ok_29:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    sll  a2, a0, a1
    # test 30: sll 0x2265b1f5, 0x91b7584a
    li   t6, 0x96c7d400
    li   gp, 30
    beq  a2, t6, ok_30
    j    fail
ok_30:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    sll  a2, a0, a1
    # test 31: sll 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0xed4d57b0
    li   gp, 31
    beq  a2, t6, ok_31
    j    fail
ok_31:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    sll  a2, a0, a1
    # test 32: sll 0x18072e8c, 0x7ce42c82
    li   t6, 0x601cba30
    li   gp, 32
    beq  a2, t6, ok_32
    j    fail
ok_32:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    sll  a2, a0, a1
    # test 33: sll 0xc324c985, 0xc4647159
    li   t6, 0xa000000
    li   gp, 33
    beq  a2, t6, ok_33
    j    fail
ok_33:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    sll  a2, a0, a1
    # test 34: sll 0x3a902931, 0x9755d4c1
    li   t6, 0x75205262
    li   gp, 34
    beq  a2, t6, ok_34
    j    fail
ok_34:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    sll  a2, a0, a1
    # test 35: sll 0x6839eb9, 0xa648a7dd
    li   t6, 0x20000000
    li   gp, 35
    beq  a2, t6, ok_35
    j    fail
ok_35:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    sll  a2, a0, a1
    # test 36: sll 0x37730edf, 0xf8130c42
    li   t6, 0xddcc3b7c
    li   gp, 36
    beq  a2, t6, ok_36
    j    fail
ok_36:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    sll  a2, a0, a1
    # test 37: sll 0x701966a0, 0xf06d3fef
    li   t6, 0xb3500000
    li   gp, 37
    beq  a2, t6, ok_37
    j    fail
ok_37:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    sll  a2, a0, a1
    # test 38: sll 0x380208a9, 0xc2cd789a
    li   t6, 0xa4000000
    li   gp, 38
    beq  a2, t6, ok_38
    j    fail
ok_38:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    sll  a2, a0, a1
    # test 39: sll 0xd66b829e, 0xea90a8f0
    li   t6, 0x829e0000
    li   gp, 39
    beq  a2, t6, ok_39
    j    fail
ok_39:
    li   a0, 0x0
    li   a1, 0x0
    slt  a2, a0, a1
    # test 40: slt 0x0, 0x0
    li   t6, 0x0
    li   gp, 40
    beq  a2, t6, ok_40
    j    fail
ok_40:
    li   a0, 0x2
    li   a1, 0x0
    slt  a2, a0, a1
    # test 41: slt 0x2, 0x0
    li   t6, 0x0
    li   gp, 41
    beq  a2, t6, ok_41
    j    fail
ok_41:
    li   a0, 0x80000000
    li   a1, 0x0
    slt  a2, a0, a1
    # test 42: slt 0x80000000, 0x0
    li   t6, 0x1
    li   gp, 42
    beq  a2, t6, ok_42
    j    fail
ok_42:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    slt  a2, a0, a1
    # test 43: slt 0x2265b1f5, 0x91b7584a
    li   t6, 0x0
    li   gp, 43
    beq  a2, t6, ok_43
    j    fail
ok_43:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    slt  a2, a0, a1
    # test 44: slt 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0x0
    li   gp, 44
    beq  a2, t6, ok_44
    j    fail
ok_44:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    slt  a2, a0, a1
    # test 45: slt 0x18072e8c, 0x7ce42c82
    li   t6, 0x1
    li   gp, 45
    beq  a2, t6, ok_45
    j    fail
ok_45:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    slt  a2, a0, a1
    # test 46: slt 0xc324c985, 0xc4647159
    li   t6, 0x1
    li   gp, 46
    beq  a2, t6, ok_46
    j    fail
ok_46:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    slt  a2, a0, a1
    # test 47: slt 0x3a902931, 0x9755d4c1
    li   t6, 0x0
    li   gp, 47
    beq  a2, t6, ok_47
    j    fail
ok_47:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    slt  a2, a0, a1
    # test 48: slt 0x6839eb9, 0xa648a7dd
    li   t6, 0x0
    li   gp, 48
    beq  a2, t6, ok_48
    j    fail
ok_48:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    slt  a2, a0, a1
    # test 49: slt 0x37730edf, 0xf8130c42
    li   t6, 0x0
    li   gp, 49
    beq  a2, t6, ok_49
    j    fail
ok_49:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    slt  a2, a0, a1
    # test 50: slt 0x701966a0, 0xf06d3fef
    li   t6, 0x0
    li   gp, 50
    beq  a2, t6, ok_50
    j    fail
ok_50:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    slt  a2, a0, a1
    # test 51: slt 0x380208a9, 0xc2cd789a
    li   t6, 0x0
    li   gp, 51
    beq  a2, t6, ok_51
    j    fail
ok_51:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    slt  a2, a0, a1
    # test 52: slt 0xd66b829e, 0xea90a8f0
    li   t6, 0x1
    li   gp, 52
    beq  a2, t6, ok_52
    j    fail
ok_52:
    li   a0, 0x0
    li   a1, 0x0
    sltu a2, a0, a1
    # test 53: sltu 0x0, 0x0
    li   t6, 0x0
    li   gp, 53
    beq  a2, t6, ok_53
    j    fail
ok_53:
    li   a0, 0x2
    li   a1, 0x0
    sltu a2, a0, a1
    # test 54: sltu 0x2, 0x0
    li   t6, 0x0
    li   gp, 54
    beq  a2, t6, ok_54
    j    fail
ok_54:
    li   a0, 0x80000000
    li   a1, 0x0
    sltu a2, a0, a1
    # test 55: sltu 0x80000000, 0x0
    li   t6, 0x0
    li   gp, 55
    beq  a2, t6, ok_55
    j    fail
ok_55:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    sltu a2, a0, a1
    # test 56: sltu 0x2265b1f5, 0x91b7584a
    li   t6, 0x1
    li   gp, 56
    beq  a2, t6, ok_56
    j    fail
ok_56:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    sltu a2, a0, a1
    # test 57: sltu 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0x1
    li   gp, 57
    beq  a2, t6, ok_57
    j    fail
ok_57:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    sltu a2, a0, a1
    # test 58: sltu 0x18072e8c, 0x7ce42c82
    li   t6, 0x1
    li   gp, 58
    beq  a2, t6, ok_58
    j    fail
ok_58:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    sltu a2, a0, a1
    # test 59: sltu 0xc324c985, 0xc4647159
    li   t6, 0x1
    li   gp, 59
    beq  a2, t6, ok_59
    j    fail
ok_59:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    sltu a2, a0, a1
    # test 60: sltu 0x3a902931, 0x9755d4c1
    li   t6, 0x1
    li   gp, 60
    beq  a2, t6, ok_60
    j    fail
ok_60:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    sltu a2, a0, a1
    # test 61: sltu 0x6839eb9, 0xa648a7dd
    li   t6, 0x1
    li   gp, 61
    beq  a2, t6, ok_61
    j    fail
ok_61:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    sltu a2, a0, a1
    # test 62: sltu 0x37730edf, 0xf8130c42
    li   t6, 0x1
    li   gp, 62
    beq  a2, t6, ok_62
    j    fail
ok_62:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    sltu a2, a0, a1
    # test 63: sltu 0x701966a0, 0xf06d3fef
    li   t6, 0x1
    li   gp, 63
    beq  a2, t6, ok_63
    j    fail
ok_63:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    sltu a2, a0, a1
    # test 64: sltu 0x380208a9, 0xc2cd789a
    li   t6, 0x1
    li   gp, 64
    beq  a2, t6, ok_64
    j    fail
ok_64:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    sltu a2, a0, a1
    # test 65: sltu 0xd66b829e, 0xea90a8f0
    li   t6, 0x1
    li   gp, 65
    beq  a2, t6, ok_65
    j    fail
ok_65:
    li   a0, 0x0
    li   a1, 0x0
    xor  a2, a0, a1
    # test 66: xor 0x0, 0x0
    li   t6, 0x0
    li   gp, 66
    beq  a2, t6, ok_66
    j    fail
ok_66:
    li   a0, 0x2
    li   a1, 0x0
    xor  a2, a0, a1
    # test 67: xor 0x2, 0x0
    li   t6, 0x2
    li   gp, 67
    beq  a2, t6, ok_67
    j    fail
ok_67:
    li   a0, 0x80000000
    li   a1, 0x0
    xor  a2, a0, a1
    # test 68: xor 0x80000000, 0x0
    li   t6, 0x80000000
    li   gp, 68
    beq  a2, t6, ok_68
    j    fail
ok_68:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    xor  a2, a0, a1
    # test 69: xor 0x2265b1f5, 0x91b7584a
    li   t6, 0xb3d2e9bf
    li   gp, 69
    beq  a2, t6, ok_69
    j    fail
ok_69:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    xor  a2, a0, a1
    # test 70: xor 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0xbc1aba3f
    li   gp, 70
    beq  a2, t6, ok_70
    j    fail
ok_70:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    xor  a2, a0, a1
    # test 71: xor 0x18072e8c, 0x7ce42c82
    li   t6, 0x64e3020e
    li   gp, 71
    beq  a2, t6, ok_71
    j    fail
ok_71:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    xor  a2, a0, a1
    # test 72: xor 0xc324c985, 0xc4647159
    li   t6, 0x740b8dc
    li   gp, 72
    beq  a2, t6, ok_72
    j    fail
ok_72:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    xor  a2, a0, a1
    # test 73: xor 0x3a902931, 0x9755d4c1
    li   t6, 0xadc5fdf0
    li   gp, 73
    beq  a2, t6, ok_73
    j    fail
ok_73:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    xor  a2, a0, a1
    # test 74: xor 0x6839eb9, 0xa648a7dd
    li   t6, 0xa0cb3964
    li   gp, 74
    beq  a2, t6, ok_74
    j    fail
ok_74:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    xor  a2, a0, a1
    # test 75: xor 0x37730edf, 0xf8130c42
    li   t6, 0xcf60029d
    li   gp, 75
    beq  a2, t6, ok_75
    j    fail
ok_75:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    xor  a2, a0, a1
    # test 76: xor 0x701966a0, 0xf06d3fef
    li   t6, 0x8074594f
    li   gp, 76
    beq  a2, t6, ok_76
    j    fail
ok_76:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    xor  a2, a0, a1
    # test 77: xor 0x380208a9, 0xc2cd789a
    li   t6, 0xfacf7033
    li   gp, 77
    beq  a2, t6, ok_77
    j    fail
ok_77:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    xor  a2, a0, a1
    # test 78: xor 0xd66b829e, 0xea90a8f0
    li   t6, 0x3cfb2a6e
    li   gp, 78
    beq  a2, t6, ok_78
    j    fail
ok_78:
    li   a0, 0x0
    li   a1, 0x0
    srl  a2, a0, a1
    # test 79: srl 0x0, 0x0
    li   t6, 0x0
    li   gp, 79
    beq  a2, t6, ok_79
    j    fail
ok_79:
    li   a0, 0x2
    li   a1, 0x0
    srl  a2, a0, a1
    # test 80: srl 0x2, 0x0
    li   t6, 0x2
    li   gp, 80
    beq  a2, t6, ok_80
    j    fail
ok_80:
    li   a0, 0x80000000
    li   a1, 0x0
    srl  a2, a0, a1
    # test 81: srl 0x80000000, 0x0
    li   t6, 0x80000000
    li   gp, 81
    beq  a2, t6, ok_81
    j    fail
ok_81:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    srl  a2, a0, a1
    # test 82: srl 0x2265b1f5, 0x91b7584a
    li   t6, 0x8996c
    li   gp, 82
    beq  a2, t6, ok_82
    j    fail
ok_82:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    srl  a2, a0, a1
    # test 83: srl 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0x7ed4d57
    li   gp, 83
    beq  a2, t6, ok_83
    j    fail
ok_83:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    srl  a2, a0, a1
    # test 84: srl 0x18072e8c, 0x7ce42c82
    li   t6, 0x601cba3
    li   gp, 84
    beq  a2, t6, ok_84
    j    fail
ok_84:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    srl  a2, a0, a1
    # test 85: srl 0xc324c985, 0xc4647159
    li   t6, 0x61
    li   gp, 85
    beq  a2, t6, ok_85
    j    fail
ok_85:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    srl  a2, a0, a1
    # test 86: srl 0x3a902931, 0x9755d4c1
    li   t6, 0x1d481498
    li   gp, 86
    beq  a2, t6, ok_86
    j    fail
ok_86:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    srl  a2, a0, a1
    # test 87: srl 0x6839eb9, 0xa648a7dd
    li   t6, 0x0
    li   gp, 87
    beq  a2, t6, ok_87
    j    fail
ok_87:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    srl  a2, a0, a1
    # test 88: srl 0x37730edf, 0xf8130c42
    li   t6, 0xddcc3b7
    li   gp, 88
    beq  a2, t6, ok_88
    j    fail
ok_88:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    srl  a2, a0, a1
    # test 89: srl 0x701966a0, 0xf06d3fef
    li   t6, 0xe032
    li   gp, 89
    beq  a2, t6, ok_89
    j    fail
ok_89:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    srl  a2, a0, a1
    # test 90: srl 0x380208a9, 0xc2cd789a
    li   t6, 0xe
    li   gp, 90
    beq  a2, t6, ok_90
    j    fail
ok_90:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    srl  a2, a0, a1
    # test 91: srl 0xd66b829e, 0xea90a8f0
    li   t6, 0xd66b
    li   gp, 91
    beq  a2, t6, ok_91
    j    fail
ok_91:
    li   a0, 0x0
    li   a1, 0x0
    sra  a2, a0, a1
    # test 92: sra 0x0, 0x0
    li   t6, 0x0
    li   gp, 92
    beq  a2, t6, ok_92
    j    fail
ok_92:
    li   a0, 0x2
    li   a1, 0x0
    sra  a2, a0, a1
    # test 93: sra 0x2, 0x0
    li   t6, 0x2
    li   gp, 93
    beq  a2, t6, ok_93
    j    fail
ok_93:
    li   a0, 0x80000000
    li   a1, 0x0
    sra  a2, a0, a1
    # test 94: sra 0x80000000, 0x0
    li   t6, 0x80000000
    li   gp, 94
    beq  a2, t6, ok_94
    j    fail
ok_94:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    sra  a2, a0, a1
    # test 95: sra 0x2265b1f5, 0x91b7584a
    li   t6, 0x8996c
    li   gp, 95
    beq  a2, t6, ok_95
    j    fail
ok_95:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    sra  a2, a0, a1
    # test 96: sra 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0x7ed4d57
    li   gp, 96
    beq  a2, t6, ok_96
    j    fail
ok_96:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    sra  a2, a0, a1
    # test 97: sra 0x18072e8c, 0x7ce42c82
    li   t6, 0x601cba3
    li   gp, 97
    beq  a2, t6, ok_97
    j    fail
ok_97:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    sra  a2, a0, a1
    # test 98: sra 0xc324c985, 0xc4647159
    li   t6, 0xffffffe1
    li   gp, 98
    beq  a2, t6, ok_98
    j    fail
ok_98:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    sra  a2, a0, a1
    # test 99: sra 0x3a902931, 0x9755d4c1
    li   t6, 0x1d481498
    li   gp, 99
    beq  a2, t6, ok_99
    j    fail
ok_99:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    sra  a2, a0, a1
    # test 100: sra 0x6839eb9, 0xa648a7dd
    li   t6, 0x0
    li   gp, 100
    beq  a2, t6, ok_100
    j    fail
ok_100:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    sra  a2, a0, a1
    # test 101: sra 0x37730edf, 0xf8130c42
    li   t6, 0xddcc3b7
    li   gp, 101
    beq  a2, t6, ok_101
    j    fail
ok_101:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    sra  a2, a0, a1
    # test 102: sra 0x701966a0, 0xf06d3fef
    li   t6, 0xe032
    li   gp, 102
    beq  a2, t6, ok_102
    j    fail
ok_102:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    sra  a2, a0, a1
    # test 103: sra 0x380208a9, 0xc2cd789a
    li   t6, 0xe
    li   gp, 103
    beq  a2, t6, ok_103
    j    fail
ok_103:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    sra  a2, a0, a1
    # test 104: sra 0xd66b829e, 0xea90a8f0
    li   t6, 0xffffd66b
    li   gp, 104
    beq  a2, t6, ok_104
    j    fail
ok_104:
    li   a0, 0x0
    li   a1, 0x0
    or   a2, a0, a1
    # test 105: or 0x0, 0x0
    li   t6, 0x0
    li   gp, 105
    beq  a2, t6, ok_105
    j    fail
ok_105:
    li   a0, 0x2
    li   a1, 0x0
    or   a2, a0, a1
    # test 106: or 0x2, 0x0
    li   t6, 0x2
    li   gp, 106
    beq  a2, t6, ok_106
    j    fail
ok_106:
    li   a0, 0x80000000
    li   a1, 0x0
    or   a2, a0, a1
    # test 107: or 0x80000000, 0x0
    li   t6, 0x80000000
    li   gp, 107
    beq  a2, t6, ok_107
    j    fail
ok_107:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    or   a2, a0, a1
    # test 108: or 0x2265b1f5, 0x91b7584a
    li   t6, 0xb3f7f9ff
    li   gp, 108
    beq  a2, t6, ok_108
    j    fail
ok_108:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    or   a2, a0, a1
    # test 109: or 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0xfedeff7f
    li   gp, 109
    beq  a2, t6, ok_109
    j    fail
ok_109:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    or   a2, a0, a1
    # test 110: or 0x18072e8c, 0x7ce42c82
    li   t6, 0x7ce72e8e
    li   gp, 110
    beq  a2, t6, ok_110
    j    fail
ok_110:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    or   a2, a0, a1
    # test 111: or 0xc324c985, 0xc4647159
    li   t6, 0xc764f9dd
    li   gp, 111
    beq  a2, t6, ok_111
    j    fail
ok_111:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    or   a2, a0, a1
    # test 112: or 0x3a902931, 0x9755d4c1
    li   t6, 0xbfd5fdf1
    li   gp, 112
    beq  a2, t6, ok_112
    j    fail
ok_112:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    or   a2, a0, a1
    # test 113: or 0x6839eb9, 0xa648a7dd
    li   t6, 0xa6cbbffd
    li   gp, 113
    beq  a2, t6, ok_113
    j    fail
ok_113:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    or   a2, a0, a1
    # test 114: or 0x37730edf, 0xf8130c42
    li   t6, 0xff730edf
    li   gp, 114
    beq  a2, t6, ok_114
    j    fail
ok_114:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    or   a2, a0, a1
    # test 115: or 0x701966a0, 0xf06d3fef
    li   t6, 0xf07d7fef
    li   gp, 115
    beq  a2, t6, ok_115
    j    fail
ok_115:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    or   a2, a0, a1
    # test 116: or 0x380208a9, 0xc2cd789a
    li   t6, 0xfacf78bb
    li   gp, 116
    beq  a2, t6, ok_116
    j    fail
ok_116:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    or   a2, a0, a1
    # test 117: or 0xd66b829e, 0xea90a8f0
    li   t6, 0xfefbaafe
    li   gp, 117
    beq  a2, t6, ok_117
    j    fail
ok_117:
    li   a0, 0x0
    li   a1, 0x0
    and  a2, a0, a1
    # test 118: and 0x0, 0x0
    li   t6, 0x0
    li   gp, 118
    beq  a2, t6, ok_118
    j    fail
ok_118:
    li   a0, 0x2
    li   a1, 0x0
    and  a2, a0, a1
    # test 119: and 0x2, 0x0
    li   t6, 0x0
    li   gp, 119
    beq  a2, t6, ok_119
    j    fail
ok_119:
    li   a0, 0x80000000
    li   a1, 0x0
    and  a2, a0, a1
    # test 120: and 0x80000000, 0x0
    li   t6, 0x0
    li   gp, 120
    beq  a2, t6, ok_120
    j    fail
ok_120:
    li   a0, 0x2265b1f5
    li   a1, 0x91b7584a
    and  a2, a0, a1
    # test 121: and 0x2265b1f5, 0x91b7584a
    li   t6, 0x251040
    li   gp, 121
    beq  a2, t6, ok_121
    j    fail
ok_121:
    li   a0, 0x7ed4d57b
    li   a1, 0xc2ce6f44
    and  a2, a0, a1
    # test 122: and 0x7ed4d57b, 0xc2ce6f44
    li   t6, 0x42c44540
    li   gp, 122
    beq  a2, t6, ok_122
    j    fail
ok_122:
    li   a0, 0x18072e8c
    li   a1, 0x7ce42c82
    and  a2, a0, a1
    # test 123: and 0x18072e8c, 0x7ce42c82
    li   t6, 0x18042c80
    li   gp, 123
    beq  a2, t6, ok_123
    j    fail
ok_123:
    li   a0, 0xc324c985
    li   a1, 0xc4647159
    and  a2, a0, a1
    # test 124: and 0xc324c985, 0xc4647159
    li   t6, 0xc0244101
    li   gp, 124
    beq  a2, t6, ok_124
    j    fail
ok_124:
    li   a0, 0x3a902931
    li   a1, 0x9755d4c1
    and  a2, a0, a1
    # test 125: and 0x3a902931, 0x9755d4c1
    li   t6, 0x12100001
    li   gp, 125
    beq  a2, t6, ok_125
    j    fail
ok_125:
    li   a0, 0x6839eb9
    li   a1, 0xa648a7dd
    and  a2, a0, a1
    # test 126: and 0x6839eb9, 0xa648a7dd
    li   t6, 0x6008699
    li   gp, 126
    beq  a2, t6, ok_126
    j    fail
ok_126:
    li   a0, 0x37730edf
    li   a1, 0xf8130c42
    and  a2, a0, a1
    # test 127: and 0x37730edf, 0xf8130c42
    li   t6, 0x30130c42
    li   gp, 127
    beq  a2, t6, ok_127
    j    fail
ok_127:
    li   a0, 0x701966a0
    li   a1, 0xf06d3fef
    and  a2, a0, a1
    # test 128: and 0x701966a0, 0xf06d3fef
    li   t6, 0x700926a0
    li   gp, 128
    beq  a2, t6, ok_128
    j    fail
ok_128:
    li   a0, 0x380208a9
    li   a1, 0xc2cd789a
    and  a2, a0, a1
    # test 129: and 0x380208a9, 0xc2cd789a
    li   t6, 0x888
    li   gp, 129
    beq  a2, t6, ok_129
    j    fail
ok_129:
    li   a0, 0xd66b829e
    li   a1, 0xea90a8f0
    and  a2, a0, a1
    # test 130: and 0xd66b829e, 0xea90a8f0
    li   t6, 0xc2008090
    li   gp, 130
    beq  a2, t6, ok_130
    j    fail
ok_130:
    li   a0, 0x80000000
    addi  a2, a0, -1058
    # test 131: addi 0x80000000, -1058
    li   t6, 0x7ffffbde
    li   gp, 131
    beq  a2, t6, ok_131
    j    fail
ok_131:
    li   a0, 0xffffffff
    addi  a2, a0, 1409
    # test 132: addi 0xffffffff, 1409
    li   t6, 0x580
    li   gp, 132
    beq  a2, t6, ok_132
    j    fail
ok_132:
    li   a0, 0x81f9c1f6
    addi  a2, a0, -493
    # test 133: addi 0x81f9c1f6, -493
    li   t6, 0x81f9c009
    li   gp, 133
    beq  a2, t6, ok_133
    j    fail
ok_133:
    li   a0, 0x80000000
    addi  a2, a0, 2042
    # test 134: addi 0x80000000, 2042
    li   t6, 0x800007fa
    li   gp, 134
    beq  a2, t6, ok_134
    j    fail
ok_134:
    li   a0, 0x1f
    addi  a2, a0, 1174
    # test 135: addi 0x1f, 1174
    li   t6, 0x4b5
    li   gp, 135
    beq  a2, t6, ok_135
    j    fail
ok_135:
    li   a0, 0x0
    addi  a2, a0, 1886
    # test 136: addi 0x0, 1886
    li   t6, 0x75e
    li   gp, 136
    beq  a2, t6, ok_136
    j    fail
ok_136:
    li   a0, 0x12345678
    slti  a2, a0, 1346
    # test 137: slti 0x12345678, 1346
    li   t6, 0x0
    li   gp, 137
    beq  a2, t6, ok_137
    j    fail
ok_137:
    li   a0, 0x2
    slti  a2, a0, 959
    # test 138: slti 0x2, 959
    li   t6, 0x1
    li   gp, 138
    beq  a2, t6, ok_138
    j    fail
ok_138:
    li   a0, 0x8c7e134f
    slti  a2, a0, 1021
    # test 139: slti 0x8c7e134f, 1021
    li   t6, 0x1
    li   gp, 139
    beq  a2, t6, ok_139
    j    fail
ok_139:
    li   a0, 0xdeadbeef
    slti  a2, a0, -1164
    # test 140: slti 0xdeadbeef, -1164
    li   t6, 0x1
    li   gp, 140
    beq  a2, t6, ok_140
    j    fail
ok_140:
    li   a0, 0x2
    slti  a2, a0, 1173
    # test 141: slti 0x2, 1173
    li   t6, 0x1
    li   gp, 141
    beq  a2, t6, ok_141
    j    fail
ok_141:
    li   a0, 0xdeadbeef
    slti  a2, a0, -1806
    # test 142: slti 0xdeadbeef, -1806
    li   t6, 0x1
    li   gp, 142
    beq  a2, t6, ok_142
    j    fail
ok_142:
    li   a0, 0x0
    sltiu a2, a0, 479
    # test 143: sltiu 0x0, 479
    li   t6, 0x1
    li   gp, 143
    beq  a2, t6, ok_143
    j    fail
ok_143:
    li   a0, 0x20
    sltiu a2, a0, 1176
    # test 144: sltiu 0x20, 1176
    li   t6, 0x1
    li   gp, 144
    beq  a2, t6, ok_144
    j    fail
ok_144:
    li   a0, 0x2
    sltiu a2, a0, -667
    # test 145: sltiu 0x2, -667
    li   t6, 0x1
    li   gp, 145
    beq  a2, t6, ok_145
    j    fail
ok_145:
    li   a0, 0x7fffffff
    sltiu a2, a0, -1948
    # test 146: sltiu 0x7fffffff, -1948
    li   t6, 0x1
    li   gp, 146
    beq  a2, t6, ok_146
    j    fail
ok_146:
    li   a0, 0x7fffffff
    sltiu a2, a0, -147
    # test 147: sltiu 0x7fffffff, -147
    li   t6, 0x1
    li   gp, 147
    beq  a2, t6, ok_147
    j    fail
ok_147:
    li   a0, 0x1f
    sltiu a2, a0, 768
    # test 148: sltiu 0x1f, 768
    li   t6, 0x1
    li   gp, 148
    beq  a2, t6, ok_148
    j    fail
ok_148:
    li   a0, 0x20
    xori  a2, a0, 846
    # test 149: xori 0x20, 846
    li   t6, 0x36e
    li   gp, 149
    beq  a2, t6, ok_149
    j    fail
ok_149:
    li   a0, 0x80000000
    xori  a2, a0, -2002
    # test 150: xori 0x80000000, -2002
    li   t6, 0x7ffff82e
    li   gp, 150
    beq  a2, t6, ok_150
    j    fail
ok_150:
    li   a0, 0x1f
    xori  a2, a0, -990
    # test 151: xori 0x1f, -990
    li   t6, 0xfffffc3d
    li   gp, 151
    beq  a2, t6, ok_151
    j    fail
ok_151:
    li   a0, 0x1f
    xori  a2, a0, -365
    # test 152: xori 0x1f, -365
    li   t6, 0xfffffe8c
    li   gp, 152
    beq  a2, t6, ok_152
    j    fail
ok_152:
    li   a0, 0x0
    xori  a2, a0, 1893
    # test 153: xori 0x0, 1893
    li   t6, 0x765
    li   gp, 153
    beq  a2, t6, ok_153
    j    fail
ok_153:
    li   a0, 0xffffffff
    xori  a2, a0, -411
    # test 154: xori 0xffffffff, -411
    li   t6, 0x19a
    li   gp, 154
    beq  a2, t6, ok_154
    j    fail
ok_154:
    li   a0, 0x1f
    ori   a2, a0, 1338
    # test 155: ori 0x1f, 1338
    li   t6, 0x53f
    li   gp, 155
    beq  a2, t6, ok_155
    j    fail
ok_155:
    li   a0, 0xffffffff
    ori   a2, a0, 1346
    # test 156: ori 0xffffffff, 1346
    li   t6, 0xffffffff
    li   gp, 156
    beq  a2, t6, ok_156
    j    fail
ok_156:
    li   a0, 0x0
    ori   a2, a0, 664
    # test 157: ori 0x0, 664
    li   t6, 0x298
    li   gp, 157
    beq  a2, t6, ok_157
    j    fail
ok_157:
    li   a0, 0x20
    ori   a2, a0, -1819
    # test 158: ori 0x20, -1819
    li   t6, 0xfffff8e5
    li   gp, 158
    beq  a2, t6, ok_158
    j    fail
ok_158:
    li   a0, 0x7fffffff
    ori   a2, a0, -597
    # test 159: ori 0x7fffffff, -597
    li   t6, 0xffffffff
    li   gp, 159
    beq  a2, t6, ok_159
    j    fail
ok_159:
    li   a0, 0x20
    ori   a2, a0, -568
    # test 160: ori 0x20, -568
    li   t6, 0xfffffde8
    li   gp, 160
    beq  a2, t6, ok_160
    j    fail
ok_160:
    li   a0, 0x1
    andi  a2, a0, 43
    # test 161: andi 0x1, 43
    li   t6, 0x1
    li   gp, 161
    beq  a2, t6, ok_161
    j    fail
ok_161:
    li   a0, 0x84f3dd6
    andi  a2, a0, -1471
    # test 162: andi 0x84f3dd6, -1471
    li   t6, 0x84f3840
    li   gp, 162
    beq  a2, t6, ok_162
    j    fail
ok_162:
    li   a0, 0x0
    andi  a2, a0, 1662
    # test 163: andi 0x0, 1662
    li   t6, 0x0
    li   gp, 163
    beq  a2, t6, ok_163
    j    fail
ok_163:
    li   a0, 0x80000000
    andi  a2, a0, -4
    # test 164: andi 0x80000000, -4
    li   t6, 0x80000000
    li   gp, 164
    beq  a2, t6, ok_164
    j    fail
ok_164:
    li   a0, 0x1
    andi  a2, a0, -536
    # test 165: andi 0x1, -536
    li   t6, 0x0
    li   gp, 165
    beq  a2, t6, ok_165
    j    fail
ok_165:
    li   a0, 0x80000000
    andi  a2, a0, -1479
    # test 166: andi 0x80000000, -1479
    li   t6, 0x80000000
    li   gp, 166
    beq  a2, t6, ok_166
    j    fail
ok_166:
    li   a0, 0x2
    slli  a2, a0, 16
    # test 167: slli 0x2, 16
    li   t6, 0x20000
    li   gp, 167
    beq  a2, t6, ok_167
    j    fail
ok_167:
    li   a0, 0x2
    slli  a2, a0, 17
    # test 168: slli 0x2, 17
    li   t6, 0x40000
    li   gp, 168
    beq  a2, t6, ok_168
    j    fail
ok_168:
    li   a0, 0x80000000
    slli  a2, a0, 29
    # test 169: slli 0x80000000, 29
    li   t6, 0x0
    li   gp, 169
    beq  a2, t6, ok_169
    j    fail
ok_169:
    li   a0, 0xffffffff
    slli  a2, a0, 31
    # test 170: slli 0xffffffff, 31
    li   t6, 0x80000000
    li   gp, 170
    beq  a2, t6, ok_170
    j    fail
ok_170:
    li   a0, 0x1
    slli  a2, a0, 1
    # test 171: slli 0x1, 1
    li   t6, 0x2
    li   gp, 171
    beq  a2, t6, ok_171
    j    fail
ok_171:
    li   a0, 0x12345678
    slli  a2, a0, 21
    # test 172: slli 0x12345678, 21
    li   t6, 0xcf000000
    li   gp, 172
    beq  a2, t6, ok_172
    j    fail
ok_172:
    li   a0, 0x7fffffff
    srli  a2, a0, 16
    # test 173: srli 0x7fffffff, 16
    li   t6, 0x7fff
    li   gp, 173
    beq  a2, t6, ok_173
    j    fail
ok_173:
    li   a0, 0x80000000
    srli  a2, a0, 13
    # test 174: srli 0x80000000, 13
    li   t6, 0x40000
    li   gp, 174
    beq  a2, t6, ok_174
    j    fail
ok_174:
    li   a0, 0x20
    srli  a2, a0, 27
    # test 175: srli 0x20, 27
    li   t6, 0x0
    li   gp, 175
    beq  a2, t6, ok_175
    j    fail
ok_175:
    li   a0, 0x0
    srli  a2, a0, 14
    # test 176: srli 0x0, 14
    li   t6, 0x0
    li   gp, 176
    beq  a2, t6, ok_176
    j    fail
ok_176:
    li   a0, 0x12345678
    srli  a2, a0, 9
    # test 177: srli 0x12345678, 9
    li   t6, 0x91a2b
    li   gp, 177
    beq  a2, t6, ok_177
    j    fail
ok_177:
    li   a0, 0x2
    srli  a2, a0, 28
    # test 178: srli 0x2, 28
    li   t6, 0x0
    li   gp, 178
    beq  a2, t6, ok_178
    j    fail
ok_178:
    li   a0, 0x1f
    srai  a2, a0, 27
    # test 179: srai 0x1f, 27
    li   t6, 0x0
    li   gp, 179
    beq  a2, t6, ok_179
    j    fail
ok_179:
    li   a0, 0x7fffffff
    srai  a2, a0, 28
    # test 180: srai 0x7fffffff, 28
    li   t6, 0x7
    li   gp, 180
    beq  a2, t6, ok_180
    j    fail
ok_180:
    li   a0, 0x1f
    srai  a2, a0, 1
    # test 181: srai 0x1f, 1
    li   t6, 0xf
    li   gp, 181
    beq  a2, t6, ok_181
    j    fail
ok_181:
    li   a0, 0x6518093d
    srai  a2, a0, 20
    # test 182: srai 0x6518093d, 20
    li   t6, 0x651
    li   gp, 182
    beq  a2, t6, ok_182
    j    fail
ok_182:
    li   a0, 0xa8ea37f7
    srai  a2, a0, 27
    # test 183: srai 0xa8ea37f7, 27
    li   t6, 0xfffffff5
    li   gp, 183
    beq  a2, t6, ok_183
    j    fail
ok_183:
    li   a0, 0x80000000
    srai  a2, a0, 8
    # test 184: srai 0x80000000, 8
    li   t6, 0xff800000
    li   gp, 184
    beq  a2, t6, ok_184
    j    fail
ok_184:
    addi x0, x0, 123
    # test 185: x0 is hard-wired to zero
    li   t6, 0x0
    li   gp, 185
    beq  x0, t6, ok_185
    j    fail
ok_185:
    lui  a2, 0xABCDE
    # test 186: lui
    li   t6, 0xabcde000
    li   gp, 186
    beq  a2, t6, ok_186
    j    fail
ok_186:
auipc_here:
    auipc a2, 0x1
    la   a3, auipc_here
    sub  a2, a2, a3
    # test 187: auipc = pc + (imm << 12)
    li   t6, 0x1000
    li   gp, 187
    beq  a2, t6, ok_187
    j    fail
ok_187:
    # test 188: beq 0x5, 0x5 -> taken
    li   gp, 188
    li   a0, 0x5
    li   a1, 0x5
    beq  a0, a1, br_188
    j    fail
br_188:
    j    br_188_ok
br_188_ok:
    # test 189: beq 0x5, 0x7 -> not taken
    li   gp, 189
    li   a0, 0x5
    li   a1, 0x7
    beq  a0, a1, br_189
    j    br_189_ok
br_189:
    j    fail
br_189_ok:
    # test 190: beq 0xffffffff, 0x1 -> not taken
    li   gp, 190
    li   a0, 0xffffffff
    li   a1, 0x1
    beq  a0, a1, br_190
    j    br_190_ok
br_190:
    j    fail
br_190_ok:
    # test 191: beq 0x1, 0xffffffff -> not taken
    li   gp, 191
    li   a0, 0x1
    li   a1, 0xffffffff
    beq  a0, a1, br_191
    j    br_191_ok
br_191:
    j    fail
br_191_ok:
    # test 192: beq 0x80000000, 0x7fffffff -> not taken
    li   gp, 192
    li   a0, 0x80000000
    li   a1, 0x7fffffff
    beq  a0, a1, br_192
    j    br_192_ok
br_192:
    j    fail
br_192_ok:
    # test 193: bne 0x5, 0x5 -> not taken
    li   gp, 193
    li   a0, 0x5
    li   a1, 0x5
    bne  a0, a1, br_193
    j    br_193_ok
br_193:
    j    fail
br_193_ok:
    # test 194: bne 0x5, 0x7 -> taken
    li   gp, 194
    li   a0, 0x5
    li   a1, 0x7
    bne  a0, a1, br_194
    j    fail
br_194:
    j    br_194_ok
br_194_ok:
    # test 195: bne 0xffffffff, 0x1 -> taken
    li   gp, 195
    li   a0, 0xffffffff
    li   a1, 0x1
    bne  a0, a1, br_195
    j    fail
br_195:
    j    br_195_ok
br_195_ok:
    # test 196: bne 0x1, 0xffffffff -> taken
    li   gp, 196
    li   a0, 0x1
    li   a1, 0xffffffff
    bne  a0, a1, br_196
    j    fail
br_196:
    j    br_196_ok
br_196_ok:
    # test 197: bne 0x80000000, 0x7fffffff -> taken
    li   gp, 197
    li   a0, 0x80000000
    li   a1, 0x7fffffff
    bne  a0, a1, br_197
    j    fail
br_197:
    j    br_197_ok
br_197_ok:
    # test 198: blt 0x5, 0x5 -> not taken
    li   gp, 198
    li   a0, 0x5
    li   a1, 0x5
    blt  a0, a1, br_198
    j    br_198_ok
br_198:
    j    fail
br_198_ok:
    # test 199: blt 0x5, 0x7 -> taken
    li   gp, 199
    li   a0, 0x5
    li   a1, 0x7
    blt  a0, a1, br_199
    j    fail
br_199:
    j    br_199_ok
br_199_ok:
    # test 200: blt 0xffffffff, 0x1 -> taken
    li   gp, 200
    li   a0, 0xffffffff
    li   a1, 0x1
    blt  a0, a1, br_200
    j    fail
br_200:
    j    br_200_ok
br_200_ok:
    # test 201: blt 0x1, 0xffffffff -> not taken
    li   gp, 201
    li   a0, 0x1
    li   a1, 0xffffffff
    blt  a0, a1, br_201
    j    br_201_ok
br_201:
    j    fail
br_201_ok:
    # test 202: blt 0x80000000, 0x7fffffff -> taken
    li   gp, 202
    li   a0, 0x80000000
    li   a1, 0x7fffffff
    blt  a0, a1, br_202
    j    fail
br_202:
    j    br_202_ok
br_202_ok:
    # test 203: bge 0x5, 0x5 -> taken
    li   gp, 203
    li   a0, 0x5
    li   a1, 0x5
    bge  a0, a1, br_203
    j    fail
br_203:
    j    br_203_ok
br_203_ok:
    # test 204: bge 0x5, 0x7 -> not taken
    li   gp, 204
    li   a0, 0x5
    li   a1, 0x7
    bge  a0, a1, br_204
    j    br_204_ok
br_204:
    j    fail
br_204_ok:
    # test 205: bge 0xffffffff, 0x1 -> not taken
    li   gp, 205
    li   a0, 0xffffffff
    li   a1, 0x1
    bge  a0, a1, br_205
    j    br_205_ok
br_205:
    j    fail
br_205_ok:
    # test 206: bge 0x1, 0xffffffff -> taken
    li   gp, 206
    li   a0, 0x1
    li   a1, 0xffffffff
    bge  a0, a1, br_206
    j    fail
br_206:
    j    br_206_ok
br_206_ok:
    # test 207: bge 0x80000000, 0x7fffffff -> not taken
    li   gp, 207
    li   a0, 0x80000000
    li   a1, 0x7fffffff
    bge  a0, a1, br_207
    j    br_207_ok
br_207:
    j    fail
br_207_ok:
    # test 208: bltu 0x5, 0x5 -> not taken
    li   gp, 208
    li   a0, 0x5
    li   a1, 0x5
    bltu a0, a1, br_208
    j    br_208_ok
br_208:
    j    fail
br_208_ok:
    # test 209: bltu 0x5, 0x7 -> taken
    li   gp, 209
    li   a0, 0x5
    li   a1, 0x7
    bltu a0, a1, br_209
    j    fail
br_209:
    j    br_209_ok
br_209_ok:
    # test 210: bltu 0xffffffff, 0x1 -> not taken
    li   gp, 210
    li   a0, 0xffffffff
    li   a1, 0x1
    bltu a0, a1, br_210
    j    br_210_ok
br_210:
    j    fail
br_210_ok:
    # test 211: bltu 0x1, 0xffffffff -> taken
    li   gp, 211
    li   a0, 0x1
    li   a1, 0xffffffff
    bltu a0, a1, br_211
    j    fail
br_211:
    j    br_211_ok
br_211_ok:
    # test 212: bltu 0x80000000, 0x7fffffff -> not taken
    li   gp, 212
    li   a0, 0x80000000
    li   a1, 0x7fffffff
    bltu a0, a1, br_212
    j    br_212_ok
br_212:
    j    fail
br_212_ok:
    # test 213: bgeu 0x5, 0x5 -> taken
    li   gp, 213
    li   a0, 0x5
    li   a1, 0x5
    bgeu a0, a1, br_213
    j    fail
br_213:
    j    br_213_ok
br_213_ok:
    # test 214: bgeu 0x5, 0x7 -> not taken
    li   gp, 214
    li   a0, 0x5
    li   a1, 0x7
    bgeu a0, a1, br_214
    j    br_214_ok
br_214:
    j    fail
br_214_ok:
    # test 215: bgeu 0xffffffff, 0x1 -> taken
    li   gp, 215
    li   a0, 0xffffffff
    li   a1, 0x1
    bgeu a0, a1, br_215
    j    fail
br_215:
    j    br_215_ok
br_215_ok:
    # test 216: bgeu 0x1, 0xffffffff -> not taken
    li   gp, 216
    li   a0, 0x1
    li   a1, 0xffffffff
    bgeu a0, a1, br_216
    j    br_216_ok
br_216:
    j    fail
br_216_ok:
    # test 217: bgeu 0x80000000, 0x7fffffff -> taken
    li   gp, 217
    li   a0, 0x80000000
    li   a1, 0x7fffffff
    bgeu a0, a1, br_217
    j    fail
br_217:
    j    br_217_ok
br_217_ok:
    jal  ra, jal_tgt
jal_ret:
    j    fail
jal_tgt:
    la   a3, jal_ret
    sub  a2, ra, a3
    # test 218: jal links pc+4
    li   t6, 0x0
    li   gp, 218
    beq  a2, t6, ok_218
    j    fail
ok_218:
    la   a4, jalr_tgt
    jalr ra, 1(a4)
jalr_ret:
    j    fail
jalr_tgt:
    la   a3, jalr_ret
    sub  a2, ra, a3
    # test 219: jalr links pc+4 and clears target bit 0
    li   t6, 0x0
    li   gp, 219
    beq  a2, t6, ok_219
    j    fail
ok_219:
    li   s0, 0x3c00
    li   a0, 0x81f27354
    sw   a0, 0(s0)
    lw   a2, 0(s0)
    # test 220: sw/lw
    li   t6, 0x81f27354
    li   gp, 220
    beq  a2, t6, ok_220
    j    fail
ok_220:
    lb   a2, 0(s0)
    # test 221: lb offset 0
    li   t6, 0x54
    li   gp, 221
    beq  a2, t6, ok_221
    j    fail
ok_221:
    lbu  a2, 0(s0)
    # test 222: lbu offset 0
    li   t6, 0x54
    li   gp, 222
    beq  a2, t6, ok_222
    j    fail
ok_222:
    lb   a2, 1(s0)
    # test 223: lb offset 1
    li   t6, 0x73
    li   gp, 223
    beq  a2, t6, ok_223
    j    fail
ok_223:
    lbu  a2, 1(s0)
    # test 224: lbu offset 1
    li   t6, 0x73
    li   gp, 224
    beq  a2, t6, ok_224
    j    fail
ok_224:
    lb   a2, 2(s0)
    # test 225: lb offset 2
    li   t6, 0xfffffff2
    li   gp, 225
    beq  a2, t6, ok_225
    j    fail
ok_225:
    lbu  a2, 2(s0)
    # test 226: lbu offset 2
    li   t6, 0xf2
    li   gp, 226
    beq  a2, t6, ok_226
    j    fail
ok_226:
    lb   a2, 3(s0)
    # test 227: lb offset 3
    li   t6, 0xffffff81
    li   gp, 227
    beq  a2, t6, ok_227
    j    fail
ok_227:
    lbu  a2, 3(s0)
    # test 228: lbu offset 3
    li   t6, 0x81
    li   gp, 228
    beq  a2, t6, ok_228
    j    fail
ok_228:
    lh   a2, 0(s0)
    # test 229: lh offset 0
    li   t6, 0x7354
    li   gp, 229
    beq  a2, t6, ok_229
    j    fail
ok_229:
    lhu  a2, 0(s0)
    # test 230: lhu offset 0
    li   t6, 0x7354
    li   gp, 230
    beq  a2, t6, ok_230
    j    fail
ok_230:
    lh   a2, 2(s0)
    # test 231: lh offset 2
    li   t6, 0xffff81f2
    li   gp, 231
    beq  a2, t6, ok_231
    j    fail
ok_231:
    lhu  a2, 2(s0)
    # test 232: lhu offset 2
    li   t6, 0x81f2
    li   gp, 232
    beq  a2, t6, ok_232
    j    fail
ok_232:
    li   a0, 0xAA
    sb   a0, 1(s0)
    li   a0, 0xBEEF
    sh   a0, 2(s0)
    lw   a2, 0(s0)
    # test 233: sb/sh merge into word
    li   t6, 0xbeefaa54
    li   gp, 233
    beq  a2, t6, ok_233
    j    fail
ok_233:
    sw   a0, -4(s0)
    lw   a2, -4(s0)
    # test 234: negative store/load offset
    li   t6, 0xbeef
    li   gp, 234
    beq  a2, t6, ok_234
    j    fail
ok_234:
    li   s0, 0x3c40
    li   a0, 63432
    sw   a0, 0(s0)
    li   a0, 13902
    sw   a0, 4(s0)
    li   a0, 57379
    sw   a0, 8(s0)
    li   a0, 3109
    sw   a0, 12(s0)
    li   a0, 20079
    sw   a0, 16(s0)
    li   a0, 4635
    sw   a0, 20(s0)
    li   a0, 56263
    sw   a0, 24(s0)
    li   a0, 5009
    sw   a0, 28(s0)
    li   s1, 8                # n
sort_outer:
    addi s1, s1, -1
    beqz s1, sort_done
    mv   t0, s0
    mv   t1, s1
sort_inner:
    lw   t2, 0(t0)
    lw   t3, 4(t0)
    bgeu t3, t2, no_swap
    sw   t3, 0(t0)
    sw   t2, 4(t0)
no_swap:
    addi t0, t0, 4
    addi t1, t1, -1
    bnez t1, sort_inner
    j    sort_outer
sort_done:
    li   a2, 0
    li   t1, 0
    mv   t0, s0
ck_loop:
    lw   t2, 0(t0)
    mv   t3, t1
ck_mul:
    beqz t3, ck_next
    add  a2, a2, t2
    addi t3, t3, -1
    j    ck_mul
ck_next:
    addi t0, t0, 4
    addi t1, t1, 1
    li   t4, 8
    bne  t1, t4, ck_loop
    # test 235: bubble sort + weighted checksum
    li   t6, 0x126810
    li   gp, 235
    beq  a2, t6, ok_235
    j    fail
ok_235:
pass:
    li   t0, 0x4000
    li   t1, 1
    sw   t1, 0(t0)
    ebreak
fail:
    li   t0, 0x4000
    slli t1, gp, 1
    ori  t1, t1, 1
    sw   t1, 0(t0)
    ebreak
