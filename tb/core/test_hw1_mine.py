# Homework 1, own tests for Task 1 (Zba/Zbb).
#
#   make MODULE=test_hw1_mine
#
# Author: Matevž Kovačič, Lovro Petrič

import cocotb

from rv32i import (program, li, lw, sw, addi, andi, ori, i_type, slli,
                   andn, minu, max_, clz, cpop, sh3add)
from hw1_model import BINARY, UNARY, M32
from hw1_util import SPIN, run, budget, check


def xori(rd, rs1, imm):
    return i_type(imm, rs1, 0b100, rd)


@cocotb.test()
async def test_itype_imm_looks_like_funct7(dut):
    """I-type immediates whose imm[11:5] equals a new funct7.
    If the decoder does not work correctly and it only looks at the funct7 bits
    it will mistake the I-type instruction for one of the new ones.
    """
    a = 0x8765F0F1
    cases = [
        (andi(3, 1, 0x400),  a & 0x400,                  "andi 0x400 (andn?)"),
        (ori(3, 1, 0x400),   a | 0x400,                  "ori 0x400 (orn?)"),
        (xori(3, 1, 0x400),  a ^ 0x400,                  "xori 0x400 (xnor?)"),
        (xori(3, 1, 0x0A0),  a ^ 0x0A0,                  "xori 0x0A0 (min?)"),
        (ori(3, 1, 0x0BF),   a | 0x0BF,                  "ori 0x0BF (max?)"),
        (xori(3, 1, 0x200),  (a ^ 0x200),                "xori 0x200 (sh2add?)"),
        (ori(3, 1, 0x200), (a | 0x200),                  "ori 0x200 (sh3add?)"),
        (slli(3, 1, 0),      a,                          "slli 0 (clz?)"),
        (slli(3, 1, 2),      (a << 2) & M32,             "slli 2 (cpop?)"),
    ]
    instrs = li(1, a)
    expected = {}
    for i, (word, value, label) in enumerate(cases):
        instrs += [word, sw(3, 4 * i, 0)]
        expected[4 * i] = (value, label)
    instrs.append(SPIN)
    dmem = {}
    await run(dut, program(instrs), dmem, budget(instrs))
    check(dmem, expected)

