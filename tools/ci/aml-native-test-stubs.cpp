/*
 * SPDX-License-Identifier: GPL-2.0-or-later
 *
 * Native CI only: hardware capabilities are absent, not simulated. The
 * normal Kodi code and CPU-only lifecycle logic are still linked and tested.
 */
#include "utils/AMLUtils.h"

#if defined(HAS_LIBAMCODEC)
#error "Native test fallbacks cannot be linked with libamcodec"
#endif

int aml_get_cpufamily_id() { return 0; }
bool aml_display_support_12bit(int) { return false; }
void aml_reset_audio_from_player_open() {}
void aml_reset_audio_from_window_home() {}
void aml_dv_auto_letterbox_watch_stop() {}
void aml_dv_set_xbmc_osd(bool) {}
void aml_set_disc_menu_visible(bool) {}
int aml_dv_l5_subs_signal_mode() { return 0; }
void aml_dv_set_subtitles(bool) {}
bool aml_subtitle_native_dv() { return false; }
bool aml_dv_get_l5_override(uint16_t&, uint16_t&, uint16_t&, uint16_t&) { return false; }
bool aml_dv_auto_letterbox_active() { return false; }
bool aml_dv_auto_letterbox_additive() { return false; }
bool aml_dv_auto_letterbox_get(uint16_t& top, uint16_t& bottom, uint16_t& left, uint16_t& right)
{
  top = bottom = left = right = 0;
  return false;
}
bool aml_dv_detect_active_area_override_get(int, int, uint16_t&, uint16_t&, uint16_t&, uint16_t&)
{
  return false;
}
bool aml_dv_live_frame_l5_eligible(const std::shared_ptr<const void>&) { return false; }
bool aml_subtitle_detect_active_area_get(int, int, uint16_t&, uint16_t&, uint16_t&, uint16_t&,
                                        bool, bool* preferLiveFEL)
{
  if (preferLiveFEL)
    *preferLiveFEL = false;
  return false;
}
bool aml_dv_deferred_disc_pending(const std::shared_ptr<const void>&, bool) { return false; }
void aml_dv_engage_stale_deferred_disc(const std::shared_ptr<const void>&) {}
void aml_dv_engage_deferred_disc(bool, const std::shared_ptr<const void>&) {}
void aml_dv_complete_output_transition(const std::shared_ptr<const void>&) {}
void aml_subtitle_active_area_invalidate(bool, bool) {}
uint64_t aml_dv_detect_set_playback_file(const std::string&, bool,
                                         std::shared_ptr<DETECTOR_PLAYBACK::Binding>)
{
  return 0;
}
void aml_detector_end_playback(uint64_t) {}
std::shared_ptr<const void> aml_subtitle_active_area_source(int, int) { return {}; }
void aml_dv_set_vs10_mode(unsigned int, StreamHdrType, bool) {}
void aml_toogle_video_freerun_mode() {}
DV_TYPE aml_dv_type() { return DV_TYPE_DISPLAY_LED; }
bool aml_dv_detect_active_area_stable() { return false; }
void aml_dv_detect_active_area_get(uint16_t& top, uint16_t& bottom, uint16_t& left, uint16_t& right)
{
  top = bottom = left = right = 0;
}
int aml_dv_detect_active_area_state() { return DV_DETECT_INACTIVE; }
unsigned int aml_dv_dolby_vision_mode() { return DOLBY_VISION_OUTPUT_MODE_BYPASS; }
std::string aml_video_fps_info() { return {}; }
std::string aml_video_fps_drop() { return {}; }
unsigned int aml_dv_video_processor_mode() { return 0; }
