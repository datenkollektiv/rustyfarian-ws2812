//! Gamma correction for 8-bit LED channels.
//!
//! LEDs emit light roughly in proportion to their drive value, but the eye judges brightness on a curve.
//! Without correction, the low half of the range looks washed out and fades jump at the dark end.
//!
//! This module is private: its items are re-exported from the crate root, and their docs carry the details.

use rgb::RGB8;

/// Gamma correction table for an exponent of 2.6.
///
/// Entry `i` holds `round(255 * (i / 255) ^ 2.6)`.
/// The values are generated from that formula, and the host tests recompute every entry in `f64`.
/// Zero stays zero, 255 stays 255, and the table never decreases.
/// Inputs below 24 map to 0, so very dim channels go dark.
///
/// Most callers want [`gamma8`] or [`gamma_rgb`]; the table is public for code that takes a lookup table.
///
/// # Relation to `bunting`
///
/// [`bunting`](https://docs.rs/bunting) ships `bunting::grid::GAMMA_2_0`, a table of the same shape for an exponent of about 2.0, computed as `i * i / 255`.
/// The 2.6 curve is darker through the mid-range: it maps 128 to 42 where `GAMMA_2_0` maps it to 64.
/// Both are `[u8; 256]`, so `bunting::grid::apply_brightness_gamma` accepts either.
/// The two crates apply brightness in a different order; see [`gamma_rgb`].
///
/// # Example
///
/// ```
/// use ferriswheel::GAMMA_2_6;
///
/// assert_eq!(GAMMA_2_6[0], 0);
/// assert_eq!(GAMMA_2_6[23], 0);
/// assert_eq!(GAMMA_2_6[24], 1);
/// assert_eq!(GAMMA_2_6[255], 255);
/// ```
#[rustfmt::skip]
pub const GAMMA_2_6: [u8; 256] = [
      0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,   0,
      0,   0,   0,   0,   0,   0,   0,   0,   1,   1,   1,   1,   1,   1,   1,   1,
      1,   1,   1,   1,   2,   2,   2,   2,   2,   2,   2,   2,   3,   3,   3,   3,
      3,   3,   4,   4,   4,   4,   5,   5,   5,   5,   5,   6,   6,   6,   6,   7,
      7,   7,   8,   8,   8,   9,   9,   9,  10,  10,  10,  11,  11,  11,  12,  12,
     13,  13,  13,  14,  14,  15,  15,  16,  16,  17,  17,  18,  18,  19,  19,  20,
     20,  21,  21,  22,  22,  23,  24,  24,  25,  25,  26,  27,  27,  28,  29,  29,
     30,  31,  31,  32,  33,  34,  34,  35,  36,  37,  38,  38,  39,  40,  41,  42,
     42,  43,  44,  45,  46,  47,  48,  49,  50,  51,  52,  53,  54,  55,  56,  57,
     58,  59,  60,  61,  62,  63,  64,  65,  66,  68,  69,  70,  71,  72,  73,  75,
     76,  77,  78,  80,  81,  82,  84,  85,  86,  88,  89,  90,  92,  93,  94,  96,
     97,  99, 100, 102, 103, 105, 106, 108, 109, 111, 112, 114, 115, 117, 119, 120,
    122, 124, 125, 127, 129, 130, 132, 134, 136, 137, 139, 141, 143, 145, 146, 148,
    150, 152, 154, 156, 158, 160, 162, 164, 166, 168, 170, 172, 174, 176, 178, 180,
    182, 184, 186, 188, 191, 193, 195, 197, 199, 202, 204, 206, 209, 211, 213, 215,
    218, 220, 223, 225, 227, 230, 232, 235, 237, 240, 242, 245, 247, 250, 252, 255,
];

/// Maps a linear 8-bit channel value onto the gamma 2.6 curve.
///
/// The result is `round(255 * (v / 255) ^ 2.6)`, read from [`GAMMA_2_6`].
/// Zero stays zero, 255 stays 255, and the mapping never decreases.
///
/// # Example
///
/// ```
/// use ferriswheel::gamma8;
///
/// const HALF: u8 = gamma8(128);
/// assert_eq!(HALF, 42);
/// assert_eq!(gamma8(0), 0);
/// assert_eq!(gamma8(255), 255);
/// ```
#[must_use]
pub const fn gamma8(v: u8) -> u8 {
    GAMMA_2_6[v as usize]
}

/// Gamma-corrects all three channels of a colour with [`gamma8`].
///
/// # Order with brightness
///
/// Apply gamma first and scale the brightness afterwards, as in `scale_brightness(gamma_rgb(c), level)`.
/// [`scale_brightness`](crate::scale_brightness) then acts on the corrected value, so half brightness halves the drive value.
///
/// `bunting::grid::apply_brightness_gamma` works the other way round: it scales first and looks the result up in the table.
/// There the brightness level passes through the curve as well, so the same level gives a darker result.
/// With [`GAMMA_2_6`] in that order, a brightness level below 24 turns every channel off, because inputs below 24 map to 0.
/// Neither order is wrong, but the two are not interchangeable; pick one per pipeline.
///
/// # Example
///
/// ```
/// use ferriswheel::{gamma_rgb, scale_brightness, RGB8};
///
/// const CORRECTED: RGB8 = gamma_rgb(RGB8::new(64, 128, 192));
/// assert_eq!(CORRECTED, RGB8::new(7, 42, 122));
///
/// let white = RGB8::new(255, 255, 255);
/// let gamma_first = scale_brightness(gamma_rgb(white), 128);
/// let brightness_first = gamma_rgb(scale_brightness(white, 128));
/// assert_eq!(gamma_first, RGB8::new(128, 128, 128));
/// assert_eq!(brightness_first, RGB8::new(42, 42, 42));
///
/// let dim = gamma_rgb(scale_brightness(white, 23));
/// assert_eq!(dim, RGB8::new(0, 0, 0));
/// ```
#[must_use]
pub const fn gamma_rgb(c: RGB8) -> RGB8 {
    RGB8::new(gamma8(c.r), gamma8(c.g), gamma8(c.b))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_gamma_table_matches_the_formula() {
        for i in 0..=255_u8 {
            let want = (255.0 * (f64::from(i) / 255.0).powf(2.6) + 0.5).floor();
            assert_eq!(f64::from(GAMMA_2_6[i as usize]), want, "entry {i}");
        }
    }

    #[test]
    fn test_gamma_table_endpoints_are_fixed() {
        assert_eq!(GAMMA_2_6[0], 0);
        assert_eq!(GAMMA_2_6[255], 255);
    }

    #[test]
    fn test_gamma_table_never_decreases() {
        for i in 1..=255_usize {
            assert!(GAMMA_2_6[i] >= GAMMA_2_6[i - 1], "entry {i}");
        }
    }

    #[test]
    fn test_gamma8_reads_the_table() {
        for i in 0..=255_u8 {
            assert_eq!(gamma8(i), GAMMA_2_6[i as usize], "entry {i}");
        }
    }

    #[test]
    fn test_gamma_rgb_corrects_each_channel() {
        let out = gamma_rgb(RGB8::new(64, 128, 192));
        assert_eq!(out, RGB8::new(gamma8(64), gamma8(128), gamma8(192)));
        assert_eq!(out, RGB8::new(7, 42, 122));
    }

    #[test]
    fn test_gamma_rgb_keeps_black_and_white() {
        assert_eq!(gamma_rgb(RGB8::new(0, 0, 0)), RGB8::new(0, 0, 0));
        assert_eq!(
            gamma_rgb(RGB8::new(255, 255, 255)),
            RGB8::new(255, 255, 255)
        );
    }
}
