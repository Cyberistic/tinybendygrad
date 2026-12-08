
# THE COEFFICIENT AND FIXTURE TABLES OF `codegen/decomp/transcendental.py`, AS DATA.
#
#   it.  `PI_A` is transcendental.py:125's `3.1415926218032836914`; CPython says
#   tinygrad/codegen/decomp/transcendental.py:9-11 `_lazy_map_numbers` PORTED  `xf_lazy0_*`, `xf_lazy1_*`
#
# ONE ROW PER NAME the gate asks for: `txt` is the table text (`sp.cells` splits it), the
# decimal, the `0x` spelling or the `dtypes.X` text, and `u` is the value where the name
# denotes one. A name the table lacks answers `MISSING` / `4294967295`, never a default.

import Base


type Ent is Data:
  Ent{nm: String, txt: String, u: U32}


def sp.TAB() -> List<&2, Ent>:
  [Ent{"sp.sin32", "2.6083159809786594e-06|-0.00019810690719168633|0.00833307858556509|-0.16666659712791443|1.0", 0},
   Ent{"sp.sin64", "-7.972559550090379e-18|2.810099727108632e-15|-7.647122191181588e-13|1.605904306056645e-10|-2.5052108376350205e-08|2.7557319223919875e-06|-0.00019841269841269616|0.00833333333333333|-0.16666666666666666|1.0", 0},
   Ent{"sp.exp32", "0.0001535920892|0.001339262701|0.009618384764|0.05550347269|0.2402264476|0.6931471825|1.0", 0},
   Ent{"sp.exp64", "4.4343590829265295e-10|7.0731645980857074e-09|1.0178192609217605e-07|1.3215438725113276e-06|1.5252733535175847e-05|0.00015403530451011478|0.001333355814670499|0.0096181291075976|0.055504108664820466|0.24022650695910122|0.6931471805599453|1.0", 0},
   Ent{"sp.log32", "0.4374550283|0.5764790177|0.961801290512", 0},
   Ent{"sp.log64", "0.22119417504560815|0.22007686931522777|0.26237080574885147|0.32059774779444955|0.41219859454853247|0.5770780162997059|0.9617966939260809", 0},
   Ent{"sp.topi", "0|0x00000000|683565275|0x28be60db|2475754826|0x9391054a|2131351028|0x7f09d5f4|2102212464|0x7d4d3770|920167782|0x36d8a566|1326507024|0x4f10e410", 0},
  Ent{"sp.topi.rev", "0|683565275|2475754826|2131351028|2102212464|920167782|1326507024", 0},
   Ent{"sp.fscal", "m_1_pi|0.3183098861837907|two_24|16777216.0|topi_scale|4294967296.0|neg_half_pi_over_2|3.4061215800865545e-19|nlog2e64|2.8853900817779268|nlog2e32|2.885390043258667|s_lo32|3.273447448356849e-08|one_over_075|1.3333333333333333|switch_over|30.0|pi_over_2|1.5707963267948966|cw0|-3.1414794921875|cw1|-0.0001131594181060791|cw2|-1.984187258941006e-09|cw3|-1.215420125655342e-10|pi_a|3.1415926218032837|pi_b|3.1786509424591713e-08|pi_c|1.2246467864107189e-16|pi_d|1.27366343270219e-24|xexp2_lo_32|-150|xexp2_up_32|128|flmin_16|6.1e-05|flmin_32|0.0001|denorm_scale|1.8446744073709552e+19|two_m24|5.960464477539063e-08", 0},
   Ent{"sp.m_1_pi", "0.3183098861837907", 0},
   Ent{"sp.two_24", "16777216.0", 0},
   Ent{"sp.nlog2e32", "2.885390043258667", 0},
   Ent{"sp.s_lo32", "3.273447448356849e-08", 0},
   Ent{"sp.one_over_075", "1.3333333333333333", 0},
   Ent{"sp.switch_over", "30.0", 0},
   Ent{"sp.pi_over_2", "1.5707963267948966", 0},
   Ent{"sp.cw0", "-3.1414794921875", 0},
   Ent{"sp.cw1", "-0.0001131594181060791", 0},
   Ent{"sp.cw2", "-1.984187258941006e-09", 0},
   Ent{"sp.cw3", "-1.215420125655342e-10", 0},
   Ent{"sp.xexp2_lo_32", "-150", 0},
   Ent{"sp.xexp2_up_32", "128", 0},
   Ent{"sp.flmin_32", "0.0001", 0},
   Ent{"sp.denorm_scale", "1.8446744073709552e+19", 0},
   Ent{"sp.two_m24", "5.960464477539063e-08", 0},
   Ent{"sp.fm1_32", "0x807fffff", 2155872255},
   Ent{"sp.fm2_32", "0x3f000000", 1056964608},
   Ent{"sp.fm1_16", "0x000083ff", 33791},
   Ent{"sp.fm2_16", "0x00003800", 14336},
   Ent{"sp.frac_mask", "0x007fffff", 8388607},
   Ent{"sp.de_32", "0x00000040", 64},
   Ent{"sp.q_shift", "0x0000003e", 62},
   Ent{"sp.take_window", "0x00000006", 6},
   Ent{"sp.mb_32", "0x00000017", 23},
   Ent{"sp.eb_32", "0x0000007f", 127},
   Ent{"sp.em_32", "0x000000ff", 255},
   Ent{"sp.mb_16", "0x0000000a", 10},
   Ent{"sp.eb_16", "0x0000000f", 15},
   Ent{"sp.em_16", "0x0000001f", 31},
   Ent{"sp.p_mask_hi", "", 1073741823},
   Ent{"sp.p_mask_lo", "", 4294967295},
   Ent{"sp.fm1_64_hi", "", 1048575},
   Ent{"sp.fm1_64_lo", "", 4294967295},
   Ent{"sp.fm2_64_hi", "", 1071644672},
   Ent{"sp.fm2_64_lo", "", 0},
   Ent{"sp.mant64_hi", "", 0},
   Ent{"sp.mant64_lo", "", 52},
   Ent{"sp.eb64_hi", "", 0},
   Ent{"sp.eb64_lo", "", 1023},
   Ent{"sp.em64_hi", "", 0},
   Ent{"sp.em64_lo", "", 2047},
   Ent{"sp.mb_64", "0x00000034", 52},
   Ent{"tx_dt.transcendental", "f16 f32 f64", 0},
   Ent{"tx_dt.rintk_f64", "dtypes.i64", 0},
   Ent{"tx_dt.rintk_f32", "dtypes.i32", 0},
   Ent{"tx_dt.rintk_f16", "dtypes.i16", 0},
   Ent{"tx_dt.pow2if_i64", "dtypes.f64", 0},
   Ent{"tx_dt.pow2if_i32", "dtypes.f32", 0},
   Ent{"tx_dt.pow2if_i16", "<param>", 0},
   Ent{"tx_dt.ilogb2k_f64", "dtypes.i64", 0},
   Ent{"tx_dt.ilogb2k_f32", "dtypes.i32", 0},
   Ent{"tx_dt.ilogb2k_f16", "dtypes.i16", 0},
   Ent{"tx_dt.ldexp3k_f64", "dtypes.i64", 0},
   Ent{"tx_dt.ldexp3k_f32", "dtypes.i32", 0},
   Ent{"tx_dt.ldexp3k_f16", "dtypes.i16", 0},
   Ent{"tx_dt.frexp_u_f64", "dtypes.u64", 0},
   Ent{"tx_dt.frexp_u_f32", "dtypes.u32", 0},
   Ent{"tx_dt.frexp_u_f16", "dtypes.u16", 0},
   Ent{"tx_dt.pow2if_param", "float_dtype", 0},
   Ent{"fx.sinpoly", "0.0|0.5|-0.5|1.0|-1.0|1.5707963|0.25|-0.75", 0},
   Ent{"fx.shr", "1|2|255|256|2147483647|4294967295", 0},
   Ent{"fx.shl", "1|2|255|256|2147483647|4294967295", 0},
   Ent{"fx.rintk", "0.0|-0.0|0.4|-0.4|0.5|-0.5|2.5|-2.5|10000000.0|-10000000.0", 0},
   Ent{"fx.ilogb", "0.5|0.75|1.0|1.5|3.0|1024.0|0.0001|8388608.0", 0},
   Ent{"fx.frexp_m", "0.5|1.0|1.5|3.0|-2.5|1024.0", 0},
   Ent{"fx.frexp_e", "0.5|1.0|1.5|3.0|-2.5|1024.0", 0},
   Ent{"fx.cw_r", "0.0|0.5|1.0|1.5707963|3.0|30.0|100.0|-100.0|39800.0", 0},
   Ent{"fx.cw_q", "0.0|0.5|1.0|1.5707963|3.0|30.0|100.0|-100.0|39800.0", 0},
   Ent{"fx.sps", "0.5_0|0.5_1|0.5_2|0.5_3|0.5_4|-0.5_1|1.0_2|1.5707963_2|1.5707963_1", 0},
   Ent{"fx.xsinfast", "0.0|-0.0|0.5|-0.5|1.0|-1.0|1.5707963|3.1415927|6.2831855|29.999998|30.0|30.000002|0.25|100.0|-100.0", 0},
   Ent{"fx.xsinslow", "0.0|-0.0|0.5|-0.5|1.0|-1.0|1.5707963|3.1415927|6.2831855|29.999998|0.25", 0},
   Ent{"fx.xexp2", "0.0|-0.0|0.5|-0.5|1.0|-1.0|2.0|-2.0|30.0|126.99999|127.0|127.99999|128.0|128.00001|200.0|-149.99999|-150.0|-150.00001|-200.0|100000.0|-100000.0", 0},
   Ent{"fx.xexp2sp", "0.0|-0.0|0.5|-0.5|1.0|-1.0|2.0|-2.0|30.0|126.99999|127.0|127.99999|128.0|128.00001|200.0|-149.99999|-150.0|-150.00001|-200.0|100000.0|-100000.0|inf|-inf", 0},
   Ent{"fx.xlog2", "0.0|-0.0|0.5|0.75|1.0|1.5|2.0|3.0|5e-05|9.999e-05|0.00010001|1e-30|3e-40|-1.0|1024.0|0.25|8.0", 0},
   Ent{"fx.xlog2sp", "0.0|-0.0|0.5|0.75|1.0|1.5|2.0|3.0|5e-05|9.999e-05|0.00010001|1e-30|3e-40|-1.0|1024.0|0.25|8.0|inf|-inf", 0},
   Ent{"fx.inf", "0.0|-0.0|0.5|-0.5|1.0|-1.0|inf|-inf|nan", 0},
   Ent{"fx.g", "0.0|-0.0|0.5|-0.5|1.0|-1.0|2.0|-2.0|30.0|127.99999|128.0|128.00001|-149.99999|-150.0|-150.00001|inf|-inf|nan", 0},
   Ent{"fx.special", "0.0|-0.0|0.5|-0.5|1.0|-1.0|inf|-inf|nan", 0},
   Ent{"fx.xpowval", "0.0_0.0|0.0_5.0|inf_0.0|4.0_0.0|-4.0_0.0|-0.0_3.0|-0.0_2.5|2.0_0.0|0.0_-1.0|-0.0_-3.0", 0},
   Ent{"fx.ldexp", "0.75_5|1.0_3|1.5_-2|3.0_0", 0},
   Ent{"fx.pow2if", "-1|-10|-126|0|1|10|126", 0},
   Ent{"fx.spl", "-0.5_1|0.5_0|0.5_1|0.5_2|0.5_3|0.5_4|1.0_2|1.5707963_1|1.5707963_2", 0},
   Ent{"fx.xpowp", "-0.0_2.5|-0.0_3.0|-2.0_-3.0|-2.0_2.0|-2.0_2.5|-2.0_3.0|-4.0_0.0|0.0_-1.0|0.0_0.0|0.0_5.0|0.5_2.0|2.0_0.0|2.0_0.5|4.0_0.0|inf_0.0", 0},
   Ent{"fx.lazy", "-0.0|-0.5|-1.0|-inf|0.0|0.5|1.0|inf|nan", 0}]

# A runtime name walks this list once; the two readings are two accessors on the one
# row, not two walks that differ by a word.
def sp.find.go(+q: String, xs: List<&2, Ent>, +txt: String, +u: U32) -> Ent:
  match xs:
    case Nil{}: Ent{"MISSING", txt, u}
    case Ent{nm, txt2, u2} <> t:
      +hit = String.eq(nm, q)
      sp.find.go(q, t, Bool.pick(String, hit, txt2, txt), Bool.pick(U32, hit, u2, u))

def sp.find(+q: String) -> Ent: sp.find.go(q, sp.TAB(), "MISSING", 4294967295)

def Ent.text(+e: Ent) -> String:
  match e:
    case Ent{nm, txt, u}: txt

def Ent.val(+e: Ent) -> U32:
  match e:
    case Ent{nm, txt, u}: u

# the text of `q`: a whole table, a decimal, a `0x` spelling, or a `dtypes.X`.
def sp.txt(+q: String) -> String: Ent.text(sp.find(q))

# the u32 `q` denotes; `sp.txt` is where its `0x` spelling lives.
def sp.u(+q: String) -> U32: Ent.val(sp.find(q))

# the ELEMENTS of the table `q`, in source order.
def sp.cells(+q: String) -> List<&2, String>: String.split(sp.txt(q), '|')
