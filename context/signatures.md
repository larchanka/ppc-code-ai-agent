# Codebase Signatures & Symbol Index

Quick-reference catalog of function and method signatures, arguments, and return types.

## [`code-agent.pl`](../code-agent.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `env_lookup` | `env_lookup()` | L40 | 68 |
| `parse_context_size` | `parse_context_size()` | L60 | 6 |
| `format_context_size` | `format_context_size()` | L79 | 2 |
| `init_max_tokens` | `init_max_tokens()` | L95 | 2 |
| `get_max_retries` | `get_max_retries()` | L109 | 4 |
| `get_retry_delay` | `get_retry_delay()` | L118 | 4 |
| `init_retry_config` | `init_retry_config()` | L137 | 2 |
| `get_env_file_path` | `get_env_file_path()` | L146 | 10 |
| `load_env_file` | `load_env_file()` | L153 | 2 |
| `normalize_openai_endpoint` | `normalize_openai_endpoint()` | L177 | 2 |
| `save_env_vars` | `save_env_vars()` | L191 | 2 |
| `cursor_hide` | `cursor_hide()` | L259 | 8 |
| `cursor_show` | `cursor_show()` | L265 | 16 |
| `configure_provider` | `configure_provider()` | L332 | 6 |
| `term_status_set_headless` | `term_status_set_headless()` | L382 | 2 |
| `term_status_set_output` | `term_status_set_output()` | L388 | 0 |
| `term_status_state` | `term_status_state()` | L394 | 4 |
| `term_status_enabled` | `term_status_enabled()` | L398 | 4 |
| `_sanitize_osc_7501_msg` | `_sanitize_osc_7501_msg()` | L411 | 2 |
| `format_osc_7501` | `format_osc_7501()` | L425 | 2 |
| `term_status_set` | `term_status_set()` | L439 | 14 |
| `_term_status_msg_opts` | `_term_status_msg_opts()` | L454 | 10 |
| `term_status_idle` | `term_status_idle()` | L458 | 4 |
| `term_status_working` | `term_status_working()` | L463 | 2 |
| `term_status_blocked` | `term_status_blocked()` | L468 | 2 |
| `term_status_done` | `term_status_done()` | L474 | 2 |
| `term_status_error` | `term_status_error()` | L479 | 2 |
| `term_status_clear` | `term_status_clear()` | L484 | 6 |
| `term_status_with_blocked` | `term_status_with_blocked()` | L488 | 6 |
| `_first_nonempty_param` | `_first_nonempty_param()` | L514 | 16 |
| `resolve_path_param` | `resolve_path_param()` | L523 | 12 |
| `resolve_content_param` | `resolve_content_param()` | L528 | 8 |
| `resolve_command_param` | `resolve_command_param()` | L537 | 4 |
| `_first_positive_int_param` | `_first_positive_int_param()` | L542 | 8 |
| `resolve_timeout_param` | `resolve_timeout_param()` | L557 | 4 |
| `resolve_max_output_param` | `resolve_max_output_param()` | L562 | 4 |
| `_relative_search_path` | `_relative_search_path()` | L567 | 4 |
| `_glob_to_regex` | `_glob_to_regex()` | L581 | 4 |
| `_compile_search_regex` | `_compile_search_regex()` | L635 | 2 |
| `_format_ram` | `_format_ram()` | L664 | 2 |
| `_parse_bash_version` | `_parse_bash_version()` | L677 | 2 |
| `_format_cpu_info` | `_format_cpu_info()` | L691 | 2 |
| `_format_python_versions` | `_format_python_versions()` | L707 | 2 |
| `_detect_os` | `_detect_os()` | L732 | 2 |
| `_detect_host` | `_detect_host()` | L806 | 2 |
| `_detect_cpu_family` | `_detect_cpu_family()` | L814 | 2 |
| `_detect_cpu` | `_detect_cpu()` | L829 | 2 |
| `_detect_ram` | `_detect_ram()` | L873 | 2 |
| `_detect_bash` | `_detect_bash()` | L901 | 2 |
| `_detect_perl` | `_detect_perl()` | L906 | 2 |
| `_detect_python` | `_detect_python()` | L912 | 2 |
| `detect_system_info` | `detect_system_info()` | L968 | 3 |
| `clear_system_info_cache` | `clear_system_info_cache()` | L980 | 0 |
| `get_system_info_file` | `get_system_info_file()` | L1000 | 5 |
| `load_system_info` | `load_system_info()` | L1012 | 2 |
| `save_system_info` | `save_system_info()` | L1035 | 1 |
| `_wrap_cell_text` | `_wrap_cell_text()` | L1088 | 2 |
| `format_system_info_table` | `format_system_info_table()` | L1115 | 3 |
| `get_default_system_info` | `get_default_system_info()` | L1166 | 6 |
| `get_system_info` | `get_system_info()` | L1178 | 4 |
| `_format_env_shell` | `_format_env_shell()` | L1202 | 2 |
| `_format_env_https` | `_format_env_https()` | L1229 | 2 |
| `_format_env_toolchain` | `_format_env_toolchain()` | L1251 | 2 |
| `format_system_environment_rules` | `format_system_environment_rules()` | L1265 | 2 |
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L1375 | 0 |
| `_main_intro` | `_main_intro()` | L1418 | 4 |
| `_plan_intro` | `_plan_intro()` | L1434 | 4 |
| `_build_intro` | `_build_intro()` | L1450 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L1465 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L1483 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L1489 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L1501 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L1513 | 4 |
| `_append_project_context` | `_append_project_context()` | L1521 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L1534 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L1542 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L1554 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L1562 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L1568 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L1573 | 2 |
| `read_agents_file` | `read_agents_file()` | L1592 | 2 |
| `_resolve_context_dirs` | `_resolve_context_dirs()` | L1605 | 4 |
| `_is_same_inode` | `_is_same_inode()` | L1614 | 4 |
| `get_agents_context` | `get_agents_context()` | L1625 | 2 |
| `_clean_yaml_scalar` | `_clean_yaml_scalar()` | L1651 | 2 |
| `_parse_frontmatter_block` | `_parse_frontmatter_block()` | L1663 | 2 |
| `_first_body_summary_line` | `_first_body_summary_line()` | L1688 | 2 |
| `parse_skill_frontmatter` | `parse_skill_frontmatter()` | L1700 | 2 |
| `_scan_skills_dir` | `_scan_skills_dir()` | L1730 | 2 |
| `discover_skills` | `discover_skills()` | L1751 | 2 |
| `_sanitize_skill_field` | `_sanitize_skill_field()` | L1764 | 2 |
| `get_skills_context` | `get_skills_context()` | L1773 | 2 |
| `get_current_datetime_string` | `get_current_datetime_string()` | L1810 | 0 |
| `get_current_date_string` | `get_current_date_string()` | L1822 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L1833 | 6 |
| `_interrupt_now` | `_interrupt_now()` | L1880 | 4 |
| `begin_interrupt_watch` | `begin_interrupt_watch()` | L1884 | 2 |
| `end_interrupt_watch` | `end_interrupt_watch()` | L1907 | 4 |
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L1919 | 2 |
| `is_interrupted` | `is_interrupted()` | L1923 | 0 |
| `trigger_interrupt` | `trigger_interrupt()` | L1927 | 2 |
| `_read_watch_byte` | `_read_watch_byte()` | L1932 | 6 |
| `_consume_escape_sequence` | `_consume_escape_sequence()` | L1946 | 2 |
| `_handle_esc_byte` | `_handle_esc_byte()` | L1963 | 2 |
| `check_interrupt` | `check_interrupt()` | L1979 | 12 |
| `die_if_interrupted` | `die_if_interrupted()` | L2001 | 20 |
| `is_interrupt_error` | `is_interrupt_error()` | L2006 | 10 |
| `interruptible_sleep` | `interruptible_sleep()` | L2012 | 6 |
| `encode` | `encode()` | L2043 | 53 |
| `encode_string` | `encode_string()` | L2072 | 2 |
| `decode` | `decode()` | L2084 | 53 |
| `_skip_ws` | `_skip_ws()` | L2092 | 6 |
| `_decode_value` | `_decode_value()` | L2098 | 6 |
| `_decode_object` | `_decode_object()` | L2134 | 2 |
| `_decode_array` | `_decode_array()` | L2159 | 2 |
| `_decode_string` | `_decode_string()` | L2180 | 4 |
| `_is_tty_active` | `_is_tty_active()` | L2260 | 10 |
| `_has_request_body` | `_has_request_body()` | L2265 | 4 |
| `_read_and_unlink` | `_read_and_unlink()` | L2271 | 6 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L2287 | 8 |
| `_write_curl_config` | `_write_curl_config()` | L2305 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L2334 | 4 |
| `_run_curl_sync` | `_run_curl_sync()` | L2339 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L2346 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L2358 | 2 |
| `_execute_curl` | `_execute_curl()` | L2380 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L2412 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L2433 | 2 |
| `_call_api_once` | `_call_api_once()` | L2444 | 2 |
| `call_api` | `call_api()` | L2492 | 12 |
| `quote` | `quote()` | L2525 | 4 |
| `build_headers` | `build_headers()` | L2539 | 6 |
| `build_request` | `build_request()` | L2553 | 6 |
| `_merge_consecutive_anthropic_messages` | `_merge_consecutive_anthropic_messages()` | L2562 | 2 |
| `build_request_anthropic` | `build_request_anthropic()` | L2589 | 2 |
| `_gemini_content_part` | `_gemini_content_part()` | L2622 | 2 |
| `_gemini_message_parts` | `_gemini_message_parts()` | L2667 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L2680 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L2704 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L2816 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L2832 | 2 |
| `build_request_openai` | `build_request_openai()` | L2854 | 2 |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L2923 | 2 |
| `parse_response` | `parse_response()` | L2944 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L2959 | 2 |
| `parse_response_openai` | `parse_response_openai()` | L2975 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L3006 | 2 |
| `_extract_thought_signature` | `_extract_thought_signature()` | L3016 | 2 |
| `_append_gemini_text_block` | `_append_gemini_text_block()` | L3026 | 2 |
| `parse_response_gemini` | `parse_response_gemini()` | L3039 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L3077 | 4 |
| `is_response_truncated` | `is_response_truncated()` | L3086 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L3111 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L3123 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L3141 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L3158 | 2 |
| `fetch_models` | `fetch_models()` | L3181 | 2 |
| `_fetch_models_anthropic` | `_fetch_models_anthropic()` | L3213 | 2 |
| `_fetch_models_gemini` | `_fetch_models_gemini()` | L3245 | 2 |
| `_fetch_models_openai` | `_fetch_models_openai()` | L3288 | 2 |
| `gemini_key_setup` | `gemini_key_setup()` | L3336 | 2 |
| `_validate_gemini_key` | `_validate_gemini_key()` | L3423 | 0 |
| `_maybe_save_gemini_key` | `_maybe_save_gemini_key()` | L3459 | 0 |
| `_normalize_models` | `_normalize_models()` | L3502 | 2 |
| `_select_model_nontty` | `_select_model_nontty()` | L3519 | 2 |
| `_read_menu_key` | `_read_menu_key()` | L3543 | 4 |
| `_render_menu_lines` | `_render_menu_lines()` | L3601 | 2 |
| `select_model_interactive` | `select_model_interactive()` | L3642 | 2 |
| `get_sessions_dir` | `get_sessions_dir()` | L3779 | 18 |
| `get_max_saved_sessions` | `get_max_saved_sessions()` | L3787 | 2 |
| `is_valid_session_id` | `is_valid_session_id()` | L3795 | 10 |
| `atomic_write_file` | `atomic_write_file()` | L3805 | 4 |
| `_read_file_utf8` | `_read_file_utf8()` | L3839 | 6 |
| `_count_user_turns_from_messages` | `_count_user_turns_from_messages()` | L3848 | 2 |
| `_extract_session_index_entry` | `_extract_session_index_entry()` | L3871 | 4 |
| `save_sessions_index` | `save_sessions_index()` | L3890 | 6 |
| `rebuild_sessions_index` | `rebuild_sessions_index()` | L3899 | 2 |
| `load_sessions_index` | `load_sessions_index()` | L3935 | 10 |
| `_prune_old_sessions` | `_prune_old_sessions()` | L3954 | 2 |
| `save_session` | `save_session()` | L3971 | 10 |
| `load_session` | `load_session()` | L4037 | 6 |
| `delete_session` | `delete_session()` | L4053 | 2 |
| `list_sessions` | `list_sessions()` | L4070 | 2 |
| `_resolve_result` | `_resolve_result()` | L4096 | 2 |
| `resolve_session_id` | `resolve_session_id()` | L4108 | 6 |
| `get_current_model` | `get_current_model()` | L4176 | 2 |
| `get_current_provider` | `get_current_provider()` | L4180 | 2 |
| `get_current_api_url` | `get_current_api_url()` | L4184 | 2 |
| `get_auto_mode` | `get_auto_mode()` | L4188 | 2 |
| `set_auto_mode` | `set_auto_mode()` | L4192 | 4 |
| `get_max_tokens` | `get_max_tokens()` | L4198 | 2 |
| `set_max_tokens` | `set_max_tokens()` | L4202 | 2 |
| `_default_session_stats` | `_default_session_stats()` | L4213 | 6 |
| `get_session_stats` | `get_session_stats()` | L4228 | 14 |
| `record_session_api_usage` | `record_session_api_usage()` | L4238 | 4 |
| `record_session_tool_call` | `record_session_tool_call()` | L4257 | 4 |
| `record_session_subagent_call` | `record_session_subagent_call()` | L4270 | 2 |
| `generate_session_id` | `generate_session_id()` | L4280 | 4 |
| `init_session` | `init_session()` | L4299 | 6 |
| `get_current_session` | `get_current_session()` | L4320 | 6 |
| `archive_session` | `archive_session()` | L4325 | 2 |
| `handle_new_command` | `handle_new_command()` | L4333 | 2 |
| `show_help` | `show_help()` | L4347 | 2 |
| `handle_ctx_command` | `handle_ctx_command()` | L4369 | 2 |
| `handle_auto_command` | `handle_auto_command()` | L4394 | 2 |
| `handle_manual_command` | `handle_manual_command()` | L4402 | 2 |
| `handle_models_command` | `handle_models_command()` | L4410 | 2 |
| `handle_stats_command` | `handle_stats_command()` | L4437 | 2 |
| `handle_sysinfo_command` | `handle_sysinfo_command()` | L4452 | 2 |
| `compact_tool_result_content` | `compact_tool_result_content()` | L4467 | 2 |
| `estimate_session_chars` | `estimate_session_chars()` | L4523 | 4 |
| `_find_user_turn_indices` | `_find_user_turn_indices()` | L4549 | 4 |
| `count_user_turns` | `count_user_turns()` | L4575 | 6 |
| `count_assistant_turns` | `count_assistant_turns()` | L4583 | 2 |
| `compact_session_history` | `compact_session_history()` | L4596 | 4 |
| `auto_compact_session_if_needed` | `auto_compact_session_if_needed()` | L4658 | 2 |
| `handle_compact_command` | `handle_compact_command()` | L4683 | 2 |
| `_sanitize_session_title` | `_sanitize_session_title()` | L4710 | 6 |
| `sanitize_session_title` | `sanitize_session_title()` | L4724 | 0 |
| `_generate_fallback_title` | `_generate_fallback_title()` | L4728 | 2 |
| `_extract_first_user_prompt` | `_extract_first_user_prompt()` | L4739 | 2 |
| `_has_assistant_message` | `_has_assistant_message()` | L4758 | 2 |
| `generate_and_set_session_title` | `generate_and_set_session_title()` | L4767 | 4 |
| `generate_session_title` | `generate_session_title()` | L4839 | 0 |
| `switch_to_session` | `switch_to_session()` | L4843 | 4 |
| `delete_session_command` | `delete_session_command()` | L4888 | 2 |
| `handle_session_command` | `handle_session_command()` | L4920 | 2 |
| `_normalize_path` | `_normalize_path()` | L4953 | 2 |
| `get_recent_sessions` | `get_recent_sessions()` | L4960 | 2 |
| `_format_session_menu_row` | `_format_session_menu_row()` | L4994 | 4 |
| `select_session_nontty` | `select_session_nontty()` | L5027 | 2 |
| `_render_session_menu_lines` | `_render_session_menu_lines()` | L5075 | 2 |
| `select_session_interactive` | `select_session_interactive()` | L5144 | 2 |
| `handle_sessions_command` | `handle_sessions_command()` | L5282 | 2 |
| `get_hooks_dir` | `get_hooks_dir()` | L5355 | 2 |
| `hook_script_path` | `hook_script_path()` | L5362 | 2 |
| `hook_warn` | `hook_warn()` | L5368 | 2 |
| `_hook_timeout` | `_hook_timeout()` | L5373 | 2 |
| `_hook_disabled` | `_hook_disabled()` | L5378 | 2 |
| `_hook_stat_problem` | `_hook_stat_problem()` | L5385 | 2 |
| `_hook_unsafe_reason` | `_hook_unsafe_reason()` | L5392 | 2 |
| `hook_path_is_safe` | `hook_path_is_safe()` | L5406 | 2 |
| `_hook_build_payload` | `_hook_build_payload()` | L5413 | 2 |
| `_hook_env` | `_hook_env()` | L5432 | 2 |
| `_hook_write_file` | `_hook_write_file()` | L5446 | 2 |
| `_hook_slurp` | `_hook_slurp()` | L5454 | 2 |
| `_hook_exec_child` | `_hook_exec_child()` | L5470 | 2 |
| `_hook_wait` | `_hook_wait()` | L5481 | 2 |
| `_hook_collect` | `_hook_collect()` | L5494 | 2 |
| `_hook_spawn_and_wait` | `_hook_spawn_and_wait()` | L5505 | 2 |
| `_hook_run_process` | `_hook_run_process()` | L5519 | 2 |
| `_hook_new_result` | `_hook_new_result()` | L5529 | 6 |
| `_hook_add_warning` | `_hook_add_warning()` | L5538 | 8 |
| `_hook_error_result` | `_hook_error_result()` | L5543 | 4 |
| `_hook_clean_context` | `_hook_clean_context()` | L5552 | 2 |
| `_hook_trim` | `_hook_trim()` | L5561 | 4 |
| `_hook_apply_block` | `_hook_apply_block()` | L5570 | 2 |
| `_hook_apply_fields` | `_hook_apply_fields()` | L5594 | 2 |
| `_hook_parse_stdout` | `_hook_parse_stdout()` | L5606 | 2 |
| `_hook_parse_result` | `_hook_parse_result()` | L5614 | 2 |
| `_hook_skipped` | `_hook_skipped()` | L5636 | 2 |
| `_hook_execute` | `_hook_execute()` | L5644 | 2 |
| `run_hook` | `run_hook()` | L5654 | 10 |
| `hook_pre_tool_use` | `hook_pre_tool_use()` | L5668 | 2 |
| `hook_post_tool_use` | `hook_post_tool_use()` | L5678 | 2 |
| `hook_user_prompt_submit` | `hook_user_prompt_submit()` | L5690 | 2 |
| `_hook_in_subagent` | `_hook_in_subagent()` | L5700 | 4 |
| `hook_session_start` | `hook_session_start()` | L5704 | 8 |
| `hook_session_end` | `hook_session_end()` | L5714 | 8 |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L5725 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L5737 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L5748 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L5763 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L5780 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L5791 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L5815 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L5823 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L5833 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L5856 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L5865 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L5882 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L5902 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L5922 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L5940 | 2 |
| `_tool_grep` | `_tool_grep()` | L5966 | 0 |
| `_tool_glob` | `_tool_glob()` | L6046 | 0 |
| `_shell_hires_time` | `_shell_hires_time()` | L6099 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L6103 | 4 |
| `_truncate_output` | `_truncate_output()` | L6115 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L6131 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L6149 | 2 |
| `_should_show_shell_timer` | `_should_show_shell_timer()` | L6173 | 2 |
| `_clear_shell_timer` | `_clear_shell_timer()` | L6180 | 2 |
| `_update_shell_timer` | `_update_shell_timer()` | L6186 | 2 |
| `_wait_forked_child` | `_wait_forked_child()` | L6194 | 4 |
| `_execute_shell_command` | `_execute_shell_command()` | L6230 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L6262 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L6282 | 0 |
| `_parse_positive_int` | `_parse_positive_int()` | L6381 | 2 |
| `doom_loop_thresholds` | `doom_loop_thresholds()` | L6390 | 2 |
| `doom_loop_init` | `doom_loop_init()` | L6397 | 4 |
| `doom_loop_signature` | `doom_loop_signature()` | L6410 | 2 |
| `doom_loop_record` | `doom_loop_record()` | L6417 | 4 |
| `doom_loop_warning_note` | `doom_loop_warning_note()` | L6435 | 4 |
| `doom_loop_block_message` | `doom_loop_block_message()` | L6443 | 4 |
| `doom_loop_skip_message` | `doom_loop_skip_message()` | L6449 | 4 |
| `confirm` | `confirm()` | L6598 | 8 |
| `confirm_tool` | `confirm_tool()` | L6607 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L6621 | 2 |
| `format_tool_result` | `format_tool_result()` | L6650 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L6663 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L6671 | 0 |
| `run_tool` | `run_tool()` | L6689 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L6705 | 2 |
| `_normalize_subagent_type` | `_normalize_subagent_type()` | L6720 | 2 |
| `_resolve_subagent_model` | `_resolve_subagent_model()` | L6725 | 2 |
| `_extract_subagent_turn_blocks` | `_extract_subagent_turn_blocks()` | L6738 | 2 |
| `_build_subagent_continuation_prompt` | `_build_subagent_continuation_prompt()` | L6753 | 2 |
| `_execute_subagent_tool_call` | `_execute_subagent_tool_call()` | L6760 | 2 |
| `_subagent_tree_notice` | `_subagent_tree_notice()` | L6772 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L6779 | 2 |
| `_finish_subagent_with_status` | `_finish_subagent_with_status()` | L6822 | 4 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L6829 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L6835 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L6857 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L6863 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L6869 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L6877 | 2 |
| `run_subagent` | `run_subagent()` | L6885 | 2 |
| `get_mcp_config_path` | `get_mcp_config_path()` | L6992 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L7013 | 2 |
| `_trim_mcp_scalar` | `_trim_mcp_scalar()` | L7034 | 6 |
| `_parse_stdio_server_entry` | `_parse_stdio_server_entry()` | L7043 | 2 |
| `_parse_mcp_server_entry` | `_parse_mcp_server_entry()` | L7072 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L7108 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L7134 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L7151 | 4 |
| `_serialize_mcp_server_entry` | `_serialize_mcp_server_entry()` | L7203 | 2 |
| `save_mcp_config` | `save_mcp_config()` | L7230 | 4 |
| `_mcp_client_info` | `_mcp_client_info()` | L7274 | 4 |
| `mcp_build_meta` | `mcp_build_meta()` | L7282 | 4 |
| `_mcp_should_attach_meta` | `_mcp_should_attach_meta()` | L7295 | 2 |
| `mcp_build_request` | `mcp_build_request()` | L7308 | 18 |
| `mcp_build_notification` | `mcp_build_notification()` | L7331 | 2 |
| `mcp_build_discover_request` | `mcp_build_discover_request()` | L7344 | 2 |
| `mcp_build_init_request` | `mcp_build_init_request()` | L7354 | 2 |
| `mcp_build_init_notification` | `mcp_build_init_notification()` | L7370 | 2 |
| `mcp_build_tools_list_request` | `mcp_build_tools_list_request()` | L7375 | 0 |
| `mcp_build_tools_call_request` | `mcp_build_tools_call_request()` | L7382 | 2 |
| `mcp_build_tasks_get_request` | `mcp_build_tasks_get_request()` | L7391 | 2 |
| `mcp_build_tasks_cancel_request` | `mcp_build_tasks_cancel_request()` | L7398 | 2 |
| `mcp_build_tasks_update_request` | `mcp_build_tasks_update_request()` | L7405 | 2 |
| `mcp_build_skills_list_request` | `mcp_build_skills_list_request()` | L7414 | 0 |
| `mcp_build_resources_read_request` | `mcp_build_resources_read_request()` | L7421 | 2 |
| `_mcp_extract_sse_data` | `_mcp_extract_sse_data()` | L7428 | 4 |
| `mcp_parse_response` | `mcp_parse_response()` | L7445 | 0 |
| `mcp_normalize_tool_schema` | `mcp_normalize_tool_schema()` | L7484 | 2 |
| `mcp_normalize_tool` | `mcp_normalize_tool()` | L7509 | 2 |
| `_mcp_get_curl` | `_mcp_get_curl()` | L7539 | 2 |
| `_mcp_get_cacert` | `_mcp_get_cacert()` | L7548 | 2 |
| `_mcp_quote` | `_mcp_quote()` | L7557 | 0 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L7564 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L7573 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L7600 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L7624 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L7643 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L7714 | 2 |
| `_mcp_is_stdio_server` | `_mcp_is_stdio_server()` | L7868 | 10 |
| `mcp_transport_send` | `mcp_transport_send()` | L7880 | 14 |
| `_mcp_stdio_resolve_server` | `_mcp_stdio_resolve_server()` | L7895 | 8 |
| `_mcp_stdio_close_handle` | `_mcp_stdio_close_handle()` | L7904 | 4 |
| `_mcp_stdio_reap_pid` | `_mcp_stdio_reap_pid()` | L7912 | 2 |
| `mcp_stdio_close` | `mcp_stdio_close()` | L7936 | 8 |
| `_mcp_stdio_exec_child` | `_mcp_stdio_exec_child()` | L7954 | 2 |
| `_mcp_stdio_close_fhs` | `_mcp_stdio_close_fhs()` | L7995 | 2 |
| `mcp_stdio_spawn` | `mcp_stdio_spawn()` | L8001 | 2 |
| `_mcp_stdio_now` | `_mcp_stdio_now()` | L8050 | 2 |
| `_mcp_stdio_make_error` | `_mcp_stdio_make_error()` | L8054 | 6 |
| `_mcp_stdio_return_error` | `_mcp_stdio_return_error()` | L8063 | 2 |
| `_mcp_stdio_encode_payload` | `_mcp_stdio_encode_payload()` | L8070 | 4 |
| `_mcp_stdio_write_line` | `_mcp_stdio_write_line()` | L8088 | 4 |
| `_mcp_stdio_drain_stderr` | `_mcp_stdio_drain_stderr()` | L8111 | 4 |
| `_mcp_stdio_drain_available_stderr` | `_mcp_stdio_drain_available_stderr()` | L8129 | 4 |
| `_mcp_stdio_stderr_suffix` | `_mcp_stdio_stderr_suffix()` | L8146 | 6 |
| `_mcp_stdio_extract_line` | `_mcp_stdio_extract_line()` | L8159 | 2 |
| `_mcp_stdio_handle_server_request` | `_mcp_stdio_handle_server_request()` | L8171 | 2 |
| `_mcp_stdio_process_buffered_lines` | `_mcp_stdio_process_buffered_lines()` | L8196 | 2 |
| `_mcp_stdio_poll_once` | `_mcp_stdio_poll_once()` | L8215 | 2 |
| `_mcp_stdio_wait_response` | `_mcp_stdio_wait_response()` | L8250 | 2 |
| `mcp_stdio_send` | `mcp_stdio_send()` | L8278 | 2 |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L8338 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L8367 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L8379 | 6 |
| `mcp_disconnect_all` | `mcp_disconnect_all()` | L8395 | 2 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L8403 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L8433 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L8438 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L8446 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L8466 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L8471 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L8480 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L8498 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L8516 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L8534 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L8560 | 6 |
| `_mcp_format_content_item` | `_mcp_format_content_item()` | L8637 | 2 |
| `mcp_format_call_result` | `mcp_format_call_result()` | L8664 | 6 |
| `_mcp_poll_interval_sec` | `_mcp_poll_interval_sec()` | L8698 | 2 |
| `_mcp_format_task_terminal` | `_mcp_format_task_terminal()` | L8708 | 2 |
| `_mcp_coerce_elicit_value` | `_mcp_coerce_elicit_value()` | L8731 | 2 |
| `_mcp_prompt_form_field` | `_mcp_prompt_form_field()` | L8757 | 2 |
| `_mcp_elicit_form` | `_mcp_elicit_form()` | L8788 | 2 |
| `_mcp_elicit_url` | `_mcp_elicit_url()` | L8808 | 2 |
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L8823 | 4 |
| `_mcp_cancel_task` | `_mcp_cancel_task()` | L8846 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L8854 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L8912 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L8955 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L8979 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L9014 | 2 |
| `_mcp_cmd_help` | `_mcp_cmd_help()` | L9032 | 2 |
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L9046 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L9056 | 2 |
| `_mcp_format_server_target` | `_mcp_format_server_target()` | L9065 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L9079 | 2 |
| `_mcp_tokenize_args` | `_mcp_tokenize_args()` | L9108 | 2 |
| `_mcp_parse_http_headers` | `_mcp_parse_http_headers()` | L9143 | 2 |
| `_mcp_parse_stdio_add_tokens` | `_mcp_parse_stdio_add_tokens()` | L9162 | 2 |
| `_mcp_print_add_usage` | `_mcp_print_add_usage()` | L9211 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L9217 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L9280 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L9303 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L9323 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L9345 | 2 |
| `_has_hires_time` | `_has_hires_time()` | L9383 | 2 |
| `_hires_time` | `_hires_time()` | L9384 | 4 |
| `_debug_log` | `_debug_log()` | L9392 | 6 |
| `_utf8_char_len` | `_utf8_char_len()` | L9415 | 2 |
| `_char_width` | `_char_width()` | L9426 | 6 |
| `_display_width_chars` | `_display_width_chars()` | L9439 | 6 |
| `_display_width` | `_display_width()` | L9448 | 0 |
| `_term_size` | `_term_size()` | L9466 | 6 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L9488 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L9492 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L9516 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L9556 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L9572 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L9604 | 2 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L9616 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L9625 | 2 |
| `_walk_position` | `_walk_position()` | L9655 | 2 |
| `read_line_interactive` | `read_line_interactive()` | L9686 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L10037 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L10044 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L10049 | 4 |
| `_visible_width` | `_visible_width()` | L10102 | 8 |
| `_get_markdown_term_cols` | `_get_markdown_term_cols()` | L10111 | 2 |
| `_sum_widths` | `_sum_widths()` | L10125 | 2 |
| `_lock_narrow_columns` | `_lock_narrow_columns()` | L10132 | 2 |
| `_balance_col_remainder` | `_balance_col_remainder()` | L10152 | 2 |
| `_distribute_wide_columns` | `_distribute_wide_columns()` | L10181 | 2 |
| `_allocate_table_col_widths` | `_allocate_table_col_widths()` | L10196 | 2 |
| `_update_active_sgr` | `_update_active_sgr()` | L10212 | 2 |
| `_break_long_token` | `_break_long_token()` | L10222 | 2 |
| `_wrap_words_raw` | `_wrap_words_raw()` | L10251 | 2 |
| `_wrap_table_cell` | `_wrap_table_cell()` | L10290 | 4 |
| `_split_table_row` | `_split_table_row()` | L10308 | 2 |
| `_parse_table_alignment` | `_parse_table_alignment()` | L10316 | 2 |
| `_align_cell` | `_align_cell()` | L10335 | 4 |
| `_format_table_row_cells` | `_format_table_row_cells()` | L10352 | 2 |
| `_render_wrapped_grid_row` | `_render_wrapped_grid_row()` | L10368 | 2 |
| `_collect_table_metrics` | `_collect_table_metrics()` | L10390 | 2 |
| `_resolve_card_headers` | `_resolve_card_headers()` | L10407 | 2 |
| `_render_markdown_table_cards` | `_render_markdown_table_cards()` | L10419 | 2 |
| `_max_row_cols` | `_max_row_cols()` | L10449 | 2 |
| `_assemble_grid_table` | `_assemble_grid_table()` | L10458 | 2 |
| `_render_markdown_table` | `_render_markdown_table()` | L10473 | 2 |
| `_md_color` | `_md_color()` | L10496 | 18 |
| `_format_link_span` | `_format_link_span()` | L10501 | 2 |
| `format_inline_markdown` | `format_inline_markdown()` | L10509 | 10 |
| `_format_header_line` | `_format_header_line()` | L10546 | 2 |
| `_format_blockquote_line` | `_format_blockquote_line()` | L10565 | 2 |
| `_format_list_line` | `_format_list_line()` | L10576 | 2 |
| `_format_block_line` | `_format_block_line()` | L10601 | 2 |
| `_format_code_block_line` | `_format_code_block_line()` | L10630 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L10637 | 2 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L10645 | 2 |
| `render_markdown` | `render_markdown()` | L10652 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L10686 | 0 |
| `extract_basename` | `extract_basename()` | L10729 | 6 |
| `truncate_text` | `truncate_text()` | L10740 | 14 |
| `_format_line_range` | `_format_line_range()` | L10755 | 4 |
| `_summary_file_base` | `_summary_file_base()` | L10770 | 6 |
| `_summary_read_file` | `_summary_read_file()` | L10776 | 0 |
| `_summary_write_file` | `_summary_write_file()` | L10782 | 0 |
| `_summary_edit_file` | `_summary_edit_file()` | L10790 | 0 |
| `_summary_run_shell` | `_summary_run_shell()` | L10800 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L10806 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L10812 | 4 |
| `_summary_grep` | `_summary_grep()` | L10822 | 0 |
| `_summary_glob` | `_summary_glob()` | L10823 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L10825 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L10830 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L10840 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L10846 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L10870 | 4 |
| `format_tool_call` | `format_tool_call()` | L10880 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L10890 | 2 |
| `_format_dim_status` | `_format_dim_status()` | L10895 | 6 |
| `format_thinking_status` | `format_thinking_status()` | L10904 | 4 |
| `format_running_status` | `format_running_status()` | L10910 | 2 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L10916 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L10921 | 10 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L10928 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L10936 | 4 |
| `startup_status_step` | `startup_status_step()` | L10943 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L10952 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L10961 | 2 |
| `format_retry_status` | `format_retry_status()` | L10973 | 2 |
| `_format_dim_line` | `_format_dim_line()` | L10978 | 4 |
| `format_doom_loop_warning` | `format_doom_loop_warning()` | L10987 | 4 |
| `format_doom_loop_stop` | `format_doom_loop_stop()` | L10997 | 4 |
| `format_subagent_start` | `format_subagent_start()` | L11006 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L11016 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L11025 | 4 |
| `slow_print` | `slow_print()` | L11035 | 2 |
| `show_banner` | `show_banner()` | L11062 | 2 |
| `format_duration` | `format_duration()` | L11133 | 2 |
| `format_number_comma` | `format_number_comma()` | L11155 | 8 |
| `_format_stats_header` | `_format_stats_header()` | L11168 | 2 |
| `_format_stats_activity` | `_format_stats_activity()` | L11195 | 2 |
| `_format_stats_tokens` | `_format_stats_tokens()` | L11215 | 2 |
| `_format_stats_tools` | `_format_stats_tools()` | L11240 | 2 |
| `_format_stats_compaction` | `_format_stats_compaction()` | L11262 | 2 |
| `format_session_stats` | `format_session_stats()` | L11277 | 2 |
| `_extract_message_text_preview` | `_extract_message_text_preview()` | L11295 | 2 |
| `_find_recent_session_exchanges` | `_find_recent_session_exchanges()` | L11322 | 2 |
| `format_session_resume_summary` | `format_session_resume_summary()` | L11365 | 4 |
| `_decode_cli_utf8` | `_decode_cli_utf8()` | L11416 | 2 |
| `_consume_cli_value` | `_consume_cli_value()` | L11424 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L11434 | 2 |
| `_activate_resumed_session` | `_activate_resumed_session()` | L11465 | 2 |
| `_find_latest_cwd_session_id` | `_find_latest_cwd_session_id()` | L11477 | 2 |
| `init_startup_session` | `init_startup_session()` | L11486 | 2 |
| `run_prompt_mode` | `run_prompt_mode()` | L11526 | 2 |
| `handle_openai_switch` | `handle_openai_switch()` | L11545 | 2 |
| `init_application` | `init_application()` | L11630 | 2 |
| `complete_interrupted_tool_results` | `complete_interrupted_tool_results()` | L11710 | 6 |
| `_handle_request_interrupt` | `_handle_request_interrupt()` | L11734 | 2 |
| `_execute_response_blocks` | `_execute_response_blocks()` | L11748 | 2 |
| `run_request_loop` | `run_request_loop()` | L11796 | 2 |
| `execute_user_turn` | `execute_user_turn()` | L11858 | 2 |

## [`examples/hooks/post-tool-use.pl`](../examples/hooks/post-tool-use.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `read_record` | `read_record()` | L36 | 1 |
| `scalar_or_empty` | `scalar_or_empty()` | L43 | 1 |
| `record_from_data` | `record_from_data()` | L45 | 1 |
| `record_from_regex` | `record_from_regex()` | L58 | 1 |
| `json_string` | `json_string()` | L71 | 1 |
| `redact` | `redact()` | L83 | 1 |
| `json_quote` | `json_quote()` | L93 | 1 |
| `format_line` | `format_line()` | L101 | 1 |
| `log_path` | `log_path()` | L120 | 1 |
| `prepare_log` | `prepare_log()` | L126 | 1 |
| `append_line` | `append_line()` | L140 | 1 |

## [`examples/hooks/pre-tool-use.pl`](../examples/hooks/pre-tool-use.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `shell_commands` | `shell_commands()` | L33 | 1 |
| `decode_with_json_pp` | `decode_with_json_pp()` | L40 | 1 |
| `commands_from_data` | `commands_from_data()` | L46 | 1 |
| `commands_from_regex` | `commands_from_regex()` | L54 | 1 |
| `json_string_values` | `json_string_values()` | L62 | 1 |
| `json_unescape` | `json_unescape()` | L71 | 1 |
| `normalise` | `normalise()` | L83 | 1 |
| `dangerous_reason` | `dangerous_reason()` | L96 | 1 |
| `command_words` | `command_words()` | L120 | 1 |
| `segment_reason` | `segment_reason()` | L126 | 1 |

## [`examples/hooks/user-prompt-submit.pl`](../examples/hooks/user-prompt-submit.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `extract_prompt` | `extract_prompt()` | L28 | 1 |

## [`scripts/check_line_limit.pl`](../scripts/check_line_limit.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `count_lines` | `count_lines()` | L55 | 1 |

## [`scripts/check_minimum_version.pl`](../scripts/check_minimum_version.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `normalize_version` | `normalize_version()` | L93 | 2 |
| `static_check_file` | `static_check_file()` | L110 | 1 |

## [`scripts/detect_system_info.pl`](../scripts/detect_system_info.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `print_usage` | `print_usage()` | L24 | 1 |
| `run_cli` | `run_cli()` | L40 | 0 |

## [`src/cli.pl`](../src/cli.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_decode_cli_utf8` | `_decode_cli_utf8()` | L4 | 2 |
| `_consume_cli_value` | `_consume_cli_value()` | L12 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L22 | 2 |
| `_activate_resumed_session` | `_activate_resumed_session()` | L53 | 2 |
| `_find_latest_cwd_session_id` | `_find_latest_cwd_session_id()` | L65 | 2 |
| `init_startup_session` | `init_startup_session()` | L74 | 2 |
| `run_prompt_mode` | `run_prompt_mode()` | L114 | 2 |

## [`src/doom_loop.pl`](../src/doom_loop.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_parse_positive_int` | `_parse_positive_int()` | L3 | 2 |
| `doom_loop_thresholds` | `doom_loop_thresholds()` | L12 | 2 |
| `doom_loop_init` | `doom_loop_init()` | L19 | 4 |
| `doom_loop_signature` | `doom_loop_signature()` | L32 | 2 |
| `doom_loop_record` | `doom_loop_record()` | L39 | 4 |
| `doom_loop_warning_note` | `doom_loop_warning_note()` | L57 | 4 |
| `doom_loop_block_message` | `doom_loop_block_message()` | L65 | 4 |
| `doom_loop_skip_message` | `doom_loop_skip_message()` | L71 | 4 |

## [`src/header.pl`](../src/header.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `env_lookup` | `env_lookup()` | L39 | 68 |
| `parse_context_size` | `parse_context_size()` | L59 | 6 |
| `format_context_size` | `format_context_size()` | L78 | 2 |
| `init_max_tokens` | `init_max_tokens()` | L94 | 2 |
| `get_max_retries` | `get_max_retries()` | L108 | 4 |
| `get_retry_delay` | `get_retry_delay()` | L117 | 4 |
| `init_retry_config` | `init_retry_config()` | L136 | 2 |
| `get_env_file_path` | `get_env_file_path()` | L145 | 10 |
| `load_env_file` | `load_env_file()` | L152 | 2 |
| `normalize_openai_endpoint` | `normalize_openai_endpoint()` | L176 | 2 |
| `save_env_vars` | `save_env_vars()` | L190 | 2 |
| `cursor_hide` | `cursor_hide()` | L258 | 8 |
| `cursor_show` | `cursor_show()` | L264 | 16 |
| `configure_provider` | `configure_provider()` | L331 | 6 |

## [`src/hooks.pl`](../src/hooks.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_hooks_dir` | `get_hooks_dir()` | L32 | 2 |
| `hook_script_path` | `hook_script_path()` | L39 | 2 |
| `hook_warn` | `hook_warn()` | L45 | 2 |
| `_hook_timeout` | `_hook_timeout()` | L50 | 2 |
| `_hook_disabled` | `_hook_disabled()` | L55 | 2 |
| `_hook_stat_problem` | `_hook_stat_problem()` | L62 | 2 |
| `_hook_unsafe_reason` | `_hook_unsafe_reason()` | L69 | 2 |
| `hook_path_is_safe` | `hook_path_is_safe()` | L83 | 2 |
| `_hook_build_payload` | `_hook_build_payload()` | L90 | 2 |
| `_hook_env` | `_hook_env()` | L109 | 2 |
| `_hook_write_file` | `_hook_write_file()` | L123 | 2 |
| `_hook_slurp` | `_hook_slurp()` | L131 | 2 |
| `_hook_exec_child` | `_hook_exec_child()` | L147 | 2 |
| `_hook_wait` | `_hook_wait()` | L158 | 2 |
| `_hook_collect` | `_hook_collect()` | L171 | 2 |
| `_hook_spawn_and_wait` | `_hook_spawn_and_wait()` | L182 | 2 |
| `_hook_run_process` | `_hook_run_process()` | L196 | 2 |
| `_hook_new_result` | `_hook_new_result()` | L206 | 6 |
| `_hook_add_warning` | `_hook_add_warning()` | L215 | 8 |
| `_hook_error_result` | `_hook_error_result()` | L220 | 4 |
| `_hook_clean_context` | `_hook_clean_context()` | L229 | 2 |
| `_hook_trim` | `_hook_trim()` | L238 | 4 |
| `_hook_apply_block` | `_hook_apply_block()` | L247 | 2 |
| `_hook_apply_fields` | `_hook_apply_fields()` | L271 | 2 |
| `_hook_parse_stdout` | `_hook_parse_stdout()` | L283 | 2 |
| `_hook_parse_result` | `_hook_parse_result()` | L291 | 2 |
| `_hook_skipped` | `_hook_skipped()` | L313 | 2 |
| `_hook_execute` | `_hook_execute()` | L321 | 2 |
| `run_hook` | `run_hook()` | L331 | 10 |
| `hook_pre_tool_use` | `hook_pre_tool_use()` | L345 | 2 |
| `hook_post_tool_use` | `hook_post_tool_use()` | L355 | 2 |
| `hook_user_prompt_submit` | `hook_user_prompt_submit()` | L367 | 2 |
| `_hook_in_subagent` | `_hook_in_subagent()` | L377 | 4 |
| `hook_session_start` | `hook_session_start()` | L381 | 8 |
| `hook_session_end` | `hook_session_end()` | L391 | 8 |

## [`src/interrupt.pl`](../src/interrupt.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_interrupt_now` | `_interrupt_now()` | L13 | 4 |
| `begin_interrupt_watch` | `begin_interrupt_watch()` | L17 | 2 |
| `end_interrupt_watch` | `end_interrupt_watch()` | L40 | 4 |
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L52 | 2 |
| `is_interrupted` | `is_interrupted()` | L56 | 0 |
| `trigger_interrupt` | `trigger_interrupt()` | L60 | 2 |
| `_read_watch_byte` | `_read_watch_byte()` | L65 | 6 |
| `_consume_escape_sequence` | `_consume_escape_sequence()` | L79 | 2 |
| `_handle_esc_byte` | `_handle_esc_byte()` | L96 | 2 |
| `check_interrupt` | `check_interrupt()` | L112 | 12 |
| `die_if_interrupted` | `die_if_interrupted()` | L134 | 20 |
| `is_interrupt_error` | `is_interrupt_error()` | L139 | 10 |
| `interruptible_sleep` | `interruptible_sleep()` | L145 | 6 |

## [`src/json.pl`](../src/json.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `encode` | `encode()` | L7 | 53 |
| `encode_string` | `encode_string()` | L36 | 2 |
| `decode` | `decode()` | L48 | 53 |
| `_skip_ws` | `_skip_ws()` | L56 | 6 |
| `_decode_value` | `_decode_value()` | L62 | 6 |
| `_decode_object` | `_decode_object()` | L98 | 2 |
| `_decode_array` | `_decode_array()` | L123 | 2 |
| `_decode_string` | `_decode_string()` | L144 | 4 |

## [`src/main.pl`](../src/main.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `handle_openai_switch` | `handle_openai_switch()` | L3 | 2 |
| `init_application` | `init_application()` | L88 | 2 |
| `complete_interrupted_tool_results` | `complete_interrupted_tool_results()` | L168 | 6 |
| `_handle_request_interrupt` | `_handle_request_interrupt()` | L192 | 2 |
| `_execute_response_blocks` | `_execute_response_blocks()` | L206 | 2 |
| `run_request_loop` | `run_request_loop()` | L254 | 2 |
| `execute_user_turn` | `execute_user_turn()` | L316 | 2 |

## [`src/markdown.pl`](../src/markdown.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_md_color` | `_md_color()` | L3 | 18 |
| `_format_link_span` | `_format_link_span()` | L8 | 2 |
| `format_inline_markdown` | `format_inline_markdown()` | L16 | 10 |
| `_format_header_line` | `_format_header_line()` | L53 | 2 |
| `_format_blockquote_line` | `_format_blockquote_line()` | L72 | 2 |
| `_format_list_line` | `_format_list_line()` | L83 | 2 |
| `_format_block_line` | `_format_block_line()` | L108 | 2 |
| `_format_code_block_line` | `_format_code_block_line()` | L137 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L144 | 2 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L152 | 2 |
| `render_markdown` | `render_markdown()` | L159 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L193 | 0 |

## [`src/markdown_table.pl`](../src/markdown_table.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_visible_width` | `_visible_width()` | L3 | 8 |
| `_get_markdown_term_cols` | `_get_markdown_term_cols()` | L12 | 2 |
| `_sum_widths` | `_sum_widths()` | L26 | 2 |
| `_lock_narrow_columns` | `_lock_narrow_columns()` | L33 | 2 |
| `_balance_col_remainder` | `_balance_col_remainder()` | L53 | 2 |
| `_distribute_wide_columns` | `_distribute_wide_columns()` | L82 | 2 |
| `_allocate_table_col_widths` | `_allocate_table_col_widths()` | L97 | 2 |
| `_update_active_sgr` | `_update_active_sgr()` | L113 | 2 |
| `_break_long_token` | `_break_long_token()` | L123 | 2 |
| `_wrap_words_raw` | `_wrap_words_raw()` | L152 | 2 |
| `_wrap_table_cell` | `_wrap_table_cell()` | L191 | 4 |
| `_split_table_row` | `_split_table_row()` | L209 | 2 |
| `_parse_table_alignment` | `_parse_table_alignment()` | L217 | 2 |
| `_align_cell` | `_align_cell()` | L236 | 4 |
| `_format_table_row_cells` | `_format_table_row_cells()` | L253 | 2 |
| `_render_wrapped_grid_row` | `_render_wrapped_grid_row()` | L269 | 2 |
| `_collect_table_metrics` | `_collect_table_metrics()` | L291 | 2 |
| `_resolve_card_headers` | `_resolve_card_headers()` | L308 | 2 |
| `_render_markdown_table_cards` | `_render_markdown_table_cards()` | L320 | 2 |
| `_max_row_cols` | `_max_row_cols()` | L350 | 2 |
| `_assemble_grid_table` | `_assemble_grid_table()` | L359 | 2 |
| `_render_markdown_table` | `_render_markdown_table()` | L374 | 2 |

## [`src/mcp.pl`](../src/mcp.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_cmd_help` | `_mcp_cmd_help()` | L3 | 2 |
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L17 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L27 | 2 |
| `_mcp_format_server_target` | `_mcp_format_server_target()` | L36 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L50 | 2 |
| `_mcp_tokenize_args` | `_mcp_tokenize_args()` | L79 | 2 |
| `_mcp_parse_http_headers` | `_mcp_parse_http_headers()` | L114 | 2 |
| `_mcp_parse_stdio_add_tokens` | `_mcp_parse_stdio_add_tokens()` | L133 | 2 |
| `_mcp_print_add_usage` | `_mcp_print_add_usage()` | L182 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L188 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L251 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L274 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L294 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L316 | 2 |

## [`src/mcp_client.pl`](../src/mcp_client.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L4 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L33 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L45 | 6 |
| `mcp_disconnect_all` | `mcp_disconnect_all()` | L61 | 2 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L69 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L99 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L104 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L112 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L132 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L137 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L146 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L164 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L182 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L200 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L226 | 6 |

## [`src/mcp_config.pl`](../src/mcp_config.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_mcp_config_path` | `get_mcp_config_path()` | L17 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L38 | 2 |
| `_trim_mcp_scalar` | `_trim_mcp_scalar()` | L59 | 6 |
| `_parse_stdio_server_entry` | `_parse_stdio_server_entry()` | L68 | 2 |
| `_parse_mcp_server_entry` | `_parse_mcp_server_entry()` | L97 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L133 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L159 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L176 | 4 |
| `_serialize_mcp_server_entry` | `_serialize_mcp_server_entry()` | L228 | 2 |
| `save_mcp_config` | `save_mcp_config()` | L255 | 4 |

## [`src/mcp_exec.pl`](../src/mcp_exec.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_format_content_item` | `_mcp_format_content_item()` | L4 | 2 |
| `mcp_format_call_result` | `mcp_format_call_result()` | L31 | 6 |
| `_mcp_poll_interval_sec` | `_mcp_poll_interval_sec()` | L65 | 2 |
| `_mcp_format_task_terminal` | `_mcp_format_task_terminal()` | L75 | 2 |
| `_mcp_coerce_elicit_value` | `_mcp_coerce_elicit_value()` | L98 | 2 |
| `_mcp_prompt_form_field` | `_mcp_prompt_form_field()` | L124 | 2 |
| `_mcp_elicit_form` | `_mcp_elicit_form()` | L155 | 2 |
| `_mcp_elicit_url` | `_mcp_elicit_url()` | L175 | 2 |
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L190 | 4 |
| `_mcp_cancel_task` | `_mcp_cancel_task()` | L213 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L221 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L279 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L322 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L346 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L381 | 2 |

## [`src/mcp_protocol.pl`](../src/mcp_protocol.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_client_info` | `_mcp_client_info()` | L3 | 4 |
| `mcp_build_meta` | `mcp_build_meta()` | L11 | 4 |
| `_mcp_should_attach_meta` | `_mcp_should_attach_meta()` | L24 | 2 |
| `mcp_build_request` | `mcp_build_request()` | L37 | 18 |
| `mcp_build_notification` | `mcp_build_notification()` | L60 | 2 |
| `mcp_build_discover_request` | `mcp_build_discover_request()` | L73 | 2 |
| `mcp_build_init_request` | `mcp_build_init_request()` | L83 | 2 |
| `mcp_build_init_notification` | `mcp_build_init_notification()` | L99 | 2 |
| `mcp_build_tools_list_request` | `mcp_build_tools_list_request()` | L104 | 0 |
| `mcp_build_tools_call_request` | `mcp_build_tools_call_request()` | L111 | 2 |
| `mcp_build_tasks_get_request` | `mcp_build_tasks_get_request()` | L120 | 2 |
| `mcp_build_tasks_cancel_request` | `mcp_build_tasks_cancel_request()` | L127 | 2 |
| `mcp_build_tasks_update_request` | `mcp_build_tasks_update_request()` | L134 | 2 |
| `mcp_build_skills_list_request` | `mcp_build_skills_list_request()` | L143 | 0 |
| `mcp_build_resources_read_request` | `mcp_build_resources_read_request()` | L150 | 2 |
| `_mcp_extract_sse_data` | `_mcp_extract_sse_data()` | L157 | 4 |
| `mcp_parse_response` | `mcp_parse_response()` | L174 | 0 |
| `mcp_normalize_tool_schema` | `mcp_normalize_tool_schema()` | L213 | 2 |
| `mcp_normalize_tool` | `mcp_normalize_tool()` | L238 | 2 |

## [`src/mcp_stdio.pl`](../src/mcp_stdio.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_stdio_resolve_server` | `_mcp_stdio_resolve_server()` | L6 | 8 |
| `_mcp_stdio_close_handle` | `_mcp_stdio_close_handle()` | L15 | 4 |
| `_mcp_stdio_reap_pid` | `_mcp_stdio_reap_pid()` | L23 | 2 |
| `mcp_stdio_close` | `mcp_stdio_close()` | L47 | 8 |
| `_mcp_stdio_exec_child` | `_mcp_stdio_exec_child()` | L65 | 2 |
| `_mcp_stdio_close_fhs` | `_mcp_stdio_close_fhs()` | L106 | 2 |
| `mcp_stdio_spawn` | `mcp_stdio_spawn()` | L112 | 2 |
| `_mcp_stdio_now` | `_mcp_stdio_now()` | L161 | 2 |
| `_mcp_stdio_make_error` | `_mcp_stdio_make_error()` | L165 | 6 |
| `_mcp_stdio_return_error` | `_mcp_stdio_return_error()` | L174 | 2 |
| `_mcp_stdio_encode_payload` | `_mcp_stdio_encode_payload()` | L181 | 4 |
| `_mcp_stdio_write_line` | `_mcp_stdio_write_line()` | L199 | 4 |
| `_mcp_stdio_drain_stderr` | `_mcp_stdio_drain_stderr()` | L222 | 4 |
| `_mcp_stdio_drain_available_stderr` | `_mcp_stdio_drain_available_stderr()` | L240 | 4 |
| `_mcp_stdio_stderr_suffix` | `_mcp_stdio_stderr_suffix()` | L257 | 6 |
| `_mcp_stdio_extract_line` | `_mcp_stdio_extract_line()` | L270 | 2 |
| `_mcp_stdio_handle_server_request` | `_mcp_stdio_handle_server_request()` | L282 | 2 |
| `_mcp_stdio_process_buffered_lines` | `_mcp_stdio_process_buffered_lines()` | L307 | 2 |
| `_mcp_stdio_poll_once` | `_mcp_stdio_poll_once()` | L326 | 2 |
| `_mcp_stdio_wait_response` | `_mcp_stdio_wait_response()` | L361 | 2 |
| `mcp_stdio_send` | `mcp_stdio_send()` | L389 | 2 |

## [`src/mcp_transport.pl`](../src/mcp_transport.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_mcp_get_curl` | `_mcp_get_curl()` | L5 | 2 |
| `_mcp_get_cacert` | `_mcp_get_cacert()` | L14 | 2 |
| `_mcp_quote` | `_mcp_quote()` | L23 | 0 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L30 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L39 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L66 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L90 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L109 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L180 | 2 |
| `_mcp_is_stdio_server` | `_mcp_is_stdio_server()` | L334 | 10 |
| `mcp_transport_send` | `mcp_transport_send()` | L346 | 14 |

## [`src/models_menu.pl`](../src/models_menu.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_normalize_models` | `_normalize_models()` | L4 | 2 |
| `_select_model_nontty` | `_select_model_nontty()` | L21 | 2 |
| `_read_menu_key` | `_read_menu_key()` | L45 | 4 |
| `_render_menu_lines` | `_render_menu_lines()` | L103 | 2 |
| `select_model_interactive` | `select_model_interactive()` | L144 | 2 |

## [`src/prompts.pl`](../src/prompts.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L77 | 0 |
| `_main_intro` | `_main_intro()` | L120 | 4 |
| `_plan_intro` | `_plan_intro()` | L136 | 4 |
| `_build_intro` | `_build_intro()` | L152 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L167 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L185 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L191 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L203 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L215 | 4 |
| `_append_project_context` | `_append_project_context()` | L223 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L236 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L244 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L256 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L264 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L270 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L275 | 2 |

## [`src/prompts_context.pl`](../src/prompts_context.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `read_agents_file` | `read_agents_file()` | L5 | 2 |
| `_resolve_context_dirs` | `_resolve_context_dirs()` | L18 | 4 |
| `_is_same_inode` | `_is_same_inode()` | L27 | 4 |
| `get_agents_context` | `get_agents_context()` | L38 | 2 |
| `_clean_yaml_scalar` | `_clean_yaml_scalar()` | L64 | 2 |
| `_parse_frontmatter_block` | `_parse_frontmatter_block()` | L76 | 2 |
| `_first_body_summary_line` | `_first_body_summary_line()` | L101 | 2 |
| `parse_skill_frontmatter` | `parse_skill_frontmatter()` | L113 | 2 |
| `_scan_skills_dir` | `_scan_skills_dir()` | L143 | 2 |
| `discover_skills` | `discover_skills()` | L164 | 2 |
| `_sanitize_skill_field` | `_sanitize_skill_field()` | L177 | 2 |
| `get_skills_context` | `get_skills_context()` | L186 | 2 |
| `get_current_datetime_string` | `get_current_datetime_string()` | L223 | 0 |
| `get_current_date_string` | `get_current_date_string()` | L235 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L246 | 6 |

## [`src/providers.pl`](../src/providers.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `fetch_models` | `fetch_models()` | L2 | 2 |
| `_fetch_models_anthropic` | `_fetch_models_anthropic()` | L34 | 2 |
| `_fetch_models_gemini` | `_fetch_models_gemini()` | L66 | 2 |
| `_fetch_models_openai` | `_fetch_models_openai()` | L109 | 2 |
| `gemini_key_setup` | `gemini_key_setup()` | L157 | 2 |
| `_validate_gemini_key` | `_validate_gemini_key()` | L244 | 0 |
| `_maybe_save_gemini_key` | `_maybe_save_gemini_key()` | L280 | 0 |

## [`src/providers_request.pl`](../src/providers_request.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `build_headers` | `build_headers()` | L7 | 6 |
| `build_request` | `build_request()` | L21 | 6 |
| `_merge_consecutive_anthropic_messages` | `_merge_consecutive_anthropic_messages()` | L30 | 2 |
| `build_request_anthropic` | `build_request_anthropic()` | L57 | 2 |
| `_gemini_content_part` | `_gemini_content_part()` | L90 | 2 |
| `_gemini_message_parts` | `_gemini_message_parts()` | L135 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L148 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L172 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L284 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L300 | 2 |
| `build_request_openai` | `build_request_openai()` | L322 | 2 |

## [`src/providers_response.pl`](../src/providers_response.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L1 | 2 |
| `parse_response` | `parse_response()` | L22 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L37 | 2 |
| `parse_response_openai` | `parse_response_openai()` | L53 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L84 | 2 |
| `_extract_thought_signature` | `_extract_thought_signature()` | L94 | 2 |
| `_append_gemini_text_block` | `_append_gemini_text_block()` | L104 | 2 |
| `parse_response_gemini` | `parse_response_gemini()` | L117 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L155 | 4 |
| `is_response_truncated` | `is_response_truncated()` | L164 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L189 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L201 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L219 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L236 | 2 |

## [`src/session.pl`](../src/session.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_current_model` | `get_current_model()` | L2 | 2 |
| `get_current_provider` | `get_current_provider()` | L6 | 2 |
| `get_current_api_url` | `get_current_api_url()` | L10 | 2 |
| `get_auto_mode` | `get_auto_mode()` | L14 | 2 |
| `set_auto_mode` | `set_auto_mode()` | L18 | 4 |
| `get_max_tokens` | `get_max_tokens()` | L24 | 2 |
| `set_max_tokens` | `set_max_tokens()` | L28 | 2 |
| `_default_session_stats` | `_default_session_stats()` | L39 | 6 |
| `get_session_stats` | `get_session_stats()` | L54 | 14 |
| `record_session_api_usage` | `record_session_api_usage()` | L64 | 4 |
| `record_session_tool_call` | `record_session_tool_call()` | L83 | 4 |
| `record_session_subagent_call` | `record_session_subagent_call()` | L96 | 2 |
| `generate_session_id` | `generate_session_id()` | L106 | 4 |
| `init_session` | `init_session()` | L125 | 6 |
| `get_current_session` | `get_current_session()` | L146 | 6 |
| `archive_session` | `archive_session()` | L151 | 2 |
| `handle_new_command` | `handle_new_command()` | L159 | 2 |
| `show_help` | `show_help()` | L173 | 2 |
| `handle_ctx_command` | `handle_ctx_command()` | L195 | 2 |
| `handle_auto_command` | `handle_auto_command()` | L220 | 2 |
| `handle_manual_command` | `handle_manual_command()` | L228 | 2 |
| `handle_models_command` | `handle_models_command()` | L236 | 2 |
| `handle_stats_command` | `handle_stats_command()` | L263 | 2 |
| `handle_sysinfo_command` | `handle_sysinfo_command()` | L278 | 2 |

## [`src/session_compact.pl`](../src/session_compact.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `compact_tool_result_content` | `compact_tool_result_content()` | L2 | 2 |
| `estimate_session_chars` | `estimate_session_chars()` | L58 | 4 |
| `_find_user_turn_indices` | `_find_user_turn_indices()` | L84 | 4 |
| `count_user_turns` | `count_user_turns()` | L110 | 6 |
| `count_assistant_turns` | `count_assistant_turns()` | L118 | 2 |
| `compact_session_history` | `compact_session_history()` | L131 | 4 |
| `auto_compact_session_if_needed` | `auto_compact_session_if_needed()` | L193 | 2 |
| `handle_compact_command` | `handle_compact_command()` | L218 | 2 |

## [`src/session_store.pl`](../src/session_store.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_sessions_dir` | `get_sessions_dir()` | L13 | 18 |
| `get_max_saved_sessions` | `get_max_saved_sessions()` | L21 | 2 |
| `is_valid_session_id` | `is_valid_session_id()` | L29 | 10 |
| `atomic_write_file` | `atomic_write_file()` | L39 | 4 |
| `_read_file_utf8` | `_read_file_utf8()` | L73 | 6 |
| `_count_user_turns_from_messages` | `_count_user_turns_from_messages()` | L82 | 2 |
| `_extract_session_index_entry` | `_extract_session_index_entry()` | L105 | 4 |
| `save_sessions_index` | `save_sessions_index()` | L124 | 6 |
| `rebuild_sessions_index` | `rebuild_sessions_index()` | L133 | 2 |
| `load_sessions_index` | `load_sessions_index()` | L169 | 10 |
| `_prune_old_sessions` | `_prune_old_sessions()` | L188 | 2 |
| `save_session` | `save_session()` | L205 | 10 |
| `load_session` | `load_session()` | L271 | 6 |
| `delete_session` | `delete_session()` | L287 | 2 |
| `list_sessions` | `list_sessions()` | L304 | 2 |
| `_resolve_result` | `_resolve_result()` | L330 | 2 |
| `resolve_session_id` | `resolve_session_id()` | L342 | 6 |

## [`src/session_title.pl`](../src/session_title.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_sanitize_session_title` | `_sanitize_session_title()` | L6 | 6 |
| `sanitize_session_title` | `sanitize_session_title()` | L20 | 0 |
| `_generate_fallback_title` | `_generate_fallback_title()` | L24 | 2 |
| `_extract_first_user_prompt` | `_extract_first_user_prompt()` | L35 | 2 |
| `_has_assistant_message` | `_has_assistant_message()` | L54 | 2 |
| `generate_and_set_session_title` | `generate_and_set_session_title()` | L63 | 4 |
| `generate_session_title` | `generate_session_title()` | L135 | 0 |
| `switch_to_session` | `switch_to_session()` | L139 | 4 |
| `delete_session_command` | `delete_session_command()` | L184 | 2 |
| `handle_session_command` | `handle_session_command()` | L216 | 2 |

## [`src/sessions_menu.pl`](../src/sessions_menu.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_normalize_path` | `_normalize_path()` | L3 | 2 |
| `get_recent_sessions` | `get_recent_sessions()` | L10 | 2 |
| `_format_session_menu_row` | `_format_session_menu_row()` | L44 | 4 |
| `select_session_nontty` | `select_session_nontty()` | L77 | 2 |
| `_render_session_menu_lines` | `_render_session_menu_lines()` | L125 | 2 |
| `select_session_interactive` | `select_session_interactive()` | L194 | 2 |
| `handle_sessions_command` | `handle_sessions_command()` | L332 | 2 |

## [`src/subagents.pl`](../src/subagents.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_normalize_subagent_type` | `_normalize_subagent_type()` | L3 | 2 |
| `_resolve_subagent_model` | `_resolve_subagent_model()` | L8 | 2 |
| `_extract_subagent_turn_blocks` | `_extract_subagent_turn_blocks()` | L21 | 2 |
| `_build_subagent_continuation_prompt` | `_build_subagent_continuation_prompt()` | L36 | 2 |
| `_execute_subagent_tool_call` | `_execute_subagent_tool_call()` | L43 | 2 |
| `_subagent_tree_notice` | `_subagent_tree_notice()` | L55 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L62 | 2 |
| `_finish_subagent_with_status` | `_finish_subagent_with_status()` | L105 | 4 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L112 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L118 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L140 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L146 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L152 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L160 | 2 |
| `run_subagent` | `run_subagent()` | L168 | 2 |

## [`src/system_info.pl`](../src/system_info.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `get_system_info_file` | `get_system_info_file()` | L13 | 5 |
| `load_system_info` | `load_system_info()` | L25 | 2 |
| `save_system_info` | `save_system_info()` | L48 | 1 |
| `_wrap_cell_text` | `_wrap_cell_text()` | L101 | 2 |
| `format_system_info_table` | `format_system_info_table()` | L128 | 3 |
| `get_default_system_info` | `get_default_system_info()` | L179 | 6 |
| `get_system_info` | `get_system_info()` | L191 | 4 |
| `_format_env_shell` | `_format_env_shell()` | L215 | 2 |
| `_format_env_https` | `_format_env_https()` | L242 | 2 |
| `_format_env_toolchain` | `_format_env_toolchain()` | L264 | 2 |
| `format_system_environment_rules` | `format_system_environment_rules()` | L278 | 2 |

## [`src/system_info_detect.pl`](../src/system_info_detect.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_format_ram` | `_format_ram()` | L12 | 2 |
| `_parse_bash_version` | `_parse_bash_version()` | L25 | 2 |
| `_format_cpu_info` | `_format_cpu_info()` | L39 | 2 |
| `_format_python_versions` | `_format_python_versions()` | L55 | 2 |
| `_detect_os` | `_detect_os()` | L80 | 2 |
| `_detect_host` | `_detect_host()` | L154 | 2 |
| `_detect_cpu_family` | `_detect_cpu_family()` | L162 | 2 |
| `_detect_cpu` | `_detect_cpu()` | L177 | 2 |
| `_detect_ram` | `_detect_ram()` | L221 | 2 |
| `_detect_bash` | `_detect_bash()` | L249 | 2 |
| `_detect_perl` | `_detect_perl()` | L254 | 2 |
| `_detect_python` | `_detect_python()` | L260 | 2 |
| `detect_system_info` | `detect_system_info()` | L316 | 3 |
| `clear_system_info_cache` | `clear_system_info_cache()` | L328 | 0 |

## [`src/term_status.pl`](../src/term_status.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `term_status_set_headless` | `term_status_set_headless()` | L13 | 2 |
| `term_status_set_output` | `term_status_set_output()` | L19 | 0 |
| `term_status_state` | `term_status_state()` | L25 | 4 |
| `term_status_enabled` | `term_status_enabled()` | L29 | 4 |
| `_sanitize_osc_7501_msg` | `_sanitize_osc_7501_msg()` | L42 | 2 |
| `format_osc_7501` | `format_osc_7501()` | L56 | 2 |
| `term_status_set` | `term_status_set()` | L70 | 14 |
| `_term_status_msg_opts` | `_term_status_msg_opts()` | L85 | 10 |
| `term_status_idle` | `term_status_idle()` | L89 | 4 |
| `term_status_working` | `term_status_working()` | L94 | 2 |
| `term_status_blocked` | `term_status_blocked()` | L99 | 2 |
| `term_status_done` | `term_status_done()` | L105 | 2 |
| `term_status_error` | `term_status_error()` | L110 | 2 |
| `term_status_clear` | `term_status_clear()` | L115 | 6 |
| `term_status_with_blocked` | `term_status_with_blocked()` | L119 | 6 |

## [`src/terminal.pl`](../src/terminal.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `read_line_interactive` | `read_line_interactive()` | L11 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L362 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L369 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L374 | 4 |

## [`src/terminal_geometry.pl`](../src/terminal_geometry.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_has_hires_time` | `_has_hires_time()` | L8 | 2 |
| `_hires_time` | `_hires_time()` | L9 | 4 |
| `_debug_log` | `_debug_log()` | L17 | 6 |
| `_utf8_char_len` | `_utf8_char_len()` | L40 | 2 |
| `_char_width` | `_char_width()` | L51 | 6 |
| `_display_width_chars` | `_display_width_chars()` | L64 | 6 |
| `_display_width` | `_display_width()` | L73 | 0 |
| `_term_size` | `_term_size()` | L91 | 6 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L113 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L117 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L141 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L181 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L197 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L229 | 2 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L241 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L250 | 2 |
| `_walk_position` | `_walk_position()` | L280 | 2 |

## [`src/tool_params.pl`](../src/tool_params.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_first_nonempty_param` | `_first_nonempty_param()` | L2 | 16 |
| `resolve_path_param` | `resolve_path_param()` | L11 | 12 |
| `resolve_content_param` | `resolve_content_param()` | L16 | 8 |
| `resolve_command_param` | `resolve_command_param()` | L25 | 4 |
| `_first_positive_int_param` | `_first_positive_int_param()` | L30 | 8 |
| `resolve_timeout_param` | `resolve_timeout_param()` | L45 | 4 |
| `resolve_max_output_param` | `resolve_max_output_param()` | L50 | 4 |
| `_relative_search_path` | `_relative_search_path()` | L55 | 4 |
| `_glob_to_regex` | `_glob_to_regex()` | L69 | 4 |
| `_compile_search_regex` | `_compile_search_regex()` | L123 | 2 |

## [`src/tools.pl`](../src/tools.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `confirm` | `confirm()` | L142 | 8 |
| `confirm_tool` | `confirm_tool()` | L151 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L165 | 2 |
| `format_tool_result` | `format_tool_result()` | L194 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L207 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L215 | 0 |
| `run_tool` | `run_tool()` | L233 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L249 | 2 |

## [`src/tools_exec.pl`](../src/tools_exec.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_shell_hires_time` | `_shell_hires_time()` | L3 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L7 | 4 |
| `_truncate_output` | `_truncate_output()` | L19 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L35 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L53 | 2 |
| `_should_show_shell_timer` | `_should_show_shell_timer()` | L77 | 2 |
| `_clear_shell_timer` | `_clear_shell_timer()` | L84 | 2 |
| `_update_shell_timer` | `_update_shell_timer()` | L90 | 2 |
| `_wait_forked_child` | `_wait_forked_child()` | L98 | 4 |
| `_execute_shell_command` | `_execute_shell_command()` | L134 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L166 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L186 | 0 |

## [`src/tools_file.pl`](../src/tools_file.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L2 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L14 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L25 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L40 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L57 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L68 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L92 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L100 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L110 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L133 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L142 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L159 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L179 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L199 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L217 | 2 |
| `_tool_grep` | `_tool_grep()` | L243 | 0 |
| `_tool_glob` | `_tool_glob()` | L323 | 0 |

## [`src/transport.pl`](../src/transport.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_is_tty_active` | `_is_tty_active()` | L3 | 10 |
| `_has_request_body` | `_has_request_body()` | L8 | 4 |
| `_read_and_unlink` | `_read_and_unlink()` | L14 | 6 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L30 | 8 |
| `_write_curl_config` | `_write_curl_config()` | L48 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L77 | 4 |
| `_run_curl_sync` | `_run_curl_sync()` | L82 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L89 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L101 | 2 |
| `_execute_curl` | `_execute_curl()` | L123 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L155 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L176 | 2 |
| `_call_api_once` | `_call_api_once()` | L187 | 2 |
| `call_api` | `call_api()` | L235 | 12 |
| `quote` | `quote()` | L268 | 4 |

## [`src/ui.pl`](../src/ui.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `extract_basename` | `extract_basename()` | L3 | 6 |
| `truncate_text` | `truncate_text()` | L14 | 14 |
| `_format_line_range` | `_format_line_range()` | L29 | 4 |
| `_summary_file_base` | `_summary_file_base()` | L44 | 6 |
| `_summary_read_file` | `_summary_read_file()` | L50 | 0 |
| `_summary_write_file` | `_summary_write_file()` | L56 | 0 |
| `_summary_edit_file` | `_summary_edit_file()` | L64 | 0 |
| `_summary_run_shell` | `_summary_run_shell()` | L74 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L80 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L86 | 4 |
| `_summary_grep` | `_summary_grep()` | L96 | 0 |
| `_summary_glob` | `_summary_glob()` | L97 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L99 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L104 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L114 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L120 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L144 | 4 |
| `format_tool_call` | `format_tool_call()` | L154 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L164 | 2 |
| `_format_dim_status` | `_format_dim_status()` | L169 | 6 |
| `format_thinking_status` | `format_thinking_status()` | L178 | 4 |
| `format_running_status` | `format_running_status()` | L184 | 2 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L190 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L195 | 10 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L202 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L210 | 4 |
| `startup_status_step` | `startup_status_step()` | L217 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L226 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L235 | 2 |
| `format_retry_status` | `format_retry_status()` | L247 | 2 |
| `_format_dim_line` | `_format_dim_line()` | L252 | 4 |
| `format_doom_loop_warning` | `format_doom_loop_warning()` | L261 | 4 |
| `format_doom_loop_stop` | `format_doom_loop_stop()` | L271 | 4 |
| `format_subagent_start` | `format_subagent_start()` | L280 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L290 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L299 | 4 |
| `slow_print` | `slow_print()` | L309 | 2 |
| `show_banner` | `show_banner()` | L336 | 2 |

## [`src/ui_session.pl`](../src/ui_session.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `format_duration` | `format_duration()` | L3 | 2 |
| `format_number_comma` | `format_number_comma()` | L25 | 8 |
| `_format_stats_header` | `_format_stats_header()` | L38 | 2 |
| `_format_stats_activity` | `_format_stats_activity()` | L65 | 2 |
| `_format_stats_tokens` | `_format_stats_tokens()` | L85 | 2 |
| `_format_stats_tools` | `_format_stats_tools()` | L110 | 2 |
| `_format_stats_compaction` | `_format_stats_compaction()` | L132 | 2 |
| `format_session_stats` | `format_session_stats()` | L147 | 2 |
| `_extract_message_text_preview` | `_extract_message_text_preview()` | L165 | 2 |
| `_find_recent_session_exchanges` | `_find_recent_session_exchanges()` | L192 | 2 |
| `format_session_resume_summary` | `format_session_resume_summary()` | L235 | 4 |
