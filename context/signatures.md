# Codebase Signatures & Symbol Index

Quick-reference catalog of function and method signatures, arguments, and return types.

## [`code-agent.pl`](../code-agent.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `env_lookup` | `env_lookup()` | L40 | 70 |
| `parse_context_size` | `parse_context_size()` | L60 | 6 |
| `format_context_size` | `format_context_size()` | L79 | 2 |
| `init_max_tokens` | `init_max_tokens()` | L95 | 2 |
| `get_max_retries` | `get_max_retries()` | L109 | 6 |
| `get_retry_delay` | `get_retry_delay()` | L118 | 6 |
| `init_retry_config` | `init_retry_config()` | L137 | 2 |
| `get_env_file_path` | `get_env_file_path()` | L146 | 10 |
| `load_env_file` | `load_env_file()` | L153 | 2 |
| `normalize_openai_endpoint` | `normalize_openai_endpoint()` | L177 | 2 |
| `save_env_vars` | `save_env_vars()` | L191 | 2 |
| `cursor_hide` | `cursor_hide()` | L257 | 8 |
| `cursor_show` | `cursor_show()` | L263 | 16 |
| `is_streaming_enabled` | `is_streaming_enabled()` | L285 | 2 |
| `configure_provider` | `configure_provider()` | L336 | 6 |
| `term_status_set_headless` | `term_status_set_headless()` | L386 | 2 |
| `term_status_set_output` | `term_status_set_output()` | L392 | 0 |
| `term_status_state` | `term_status_state()` | L398 | 4 |
| `term_status_enabled` | `term_status_enabled()` | L402 | 4 |
| `_sanitize_osc_7501_msg` | `_sanitize_osc_7501_msg()` | L415 | 2 |
| `format_osc_7501` | `format_osc_7501()` | L429 | 2 |
| `term_status_set` | `term_status_set()` | L443 | 14 |
| `_term_status_msg_opts` | `_term_status_msg_opts()` | L458 | 10 |
| `term_status_idle` | `term_status_idle()` | L462 | 4 |
| `term_status_working` | `term_status_working()` | L467 | 2 |
| `term_status_blocked` | `term_status_blocked()` | L472 | 2 |
| `term_status_done` | `term_status_done()` | L478 | 2 |
| `term_status_error` | `term_status_error()` | L483 | 2 |
| `term_status_clear` | `term_status_clear()` | L488 | 6 |
| `term_status_with_blocked` | `term_status_with_blocked()` | L492 | 6 |
| `_first_nonempty_param` | `_first_nonempty_param()` | L518 | 14 |
| `resolve_path_param` | `resolve_path_param()` | L527 | 12 |
| `resolve_content_param` | `resolve_content_param()` | L532 | 8 |
| `resolve_command_param` | `resolve_command_param()` | L541 | 4 |
| `_first_positive_int_param` | `_first_positive_int_param()` | L546 | 8 |
| `resolve_timeout_param` | `resolve_timeout_param()` | L561 | 4 |
| `resolve_max_output_param` | `resolve_max_output_param()` | L566 | 4 |
| `_relative_search_path` | `_relative_search_path()` | L571 | 4 |
| `_glob_to_regex` | `_glob_to_regex()` | L585 | 4 |
| `_compile_search_regex` | `_compile_search_regex()` | L639 | 2 |
| `_format_ram` | `_format_ram()` | L668 | 2 |
| `_parse_bash_version` | `_parse_bash_version()` | L681 | 2 |
| `_format_cpu_info` | `_format_cpu_info()` | L695 | 2 |
| `_format_python_versions` | `_format_python_versions()` | L711 | 2 |
| `_detect_os` | `_detect_os()` | L736 | 2 |
| `_detect_host` | `_detect_host()` | L810 | 2 |
| `_detect_cpu_family` | `_detect_cpu_family()` | L818 | 2 |
| `_detect_cpu` | `_detect_cpu()` | L833 | 2 |
| `_detect_ram` | `_detect_ram()` | L877 | 2 |
| `_detect_bash` | `_detect_bash()` | L905 | 2 |
| `_detect_perl` | `_detect_perl()` | L910 | 2 |
| `_detect_python` | `_detect_python()` | L916 | 2 |
| `detect_system_info` | `detect_system_info()` | L972 | 3 |
| `clear_system_info_cache` | `clear_system_info_cache()` | L984 | 0 |
| `get_system_info_file` | `get_system_info_file()` | L1004 | 5 |
| `load_system_info` | `load_system_info()` | L1016 | 2 |
| `save_system_info` | `save_system_info()` | L1039 | 1 |
| `_wrap_cell_text` | `_wrap_cell_text()` | L1092 | 2 |
| `format_system_info_table` | `format_system_info_table()` | L1119 | 3 |
| `get_default_system_info` | `get_default_system_info()` | L1170 | 6 |
| `get_system_info` | `get_system_info()` | L1182 | 4 |
| `_format_env_shell` | `_format_env_shell()` | L1206 | 2 |
| `_format_env_https` | `_format_env_https()` | L1233 | 2 |
| `_format_env_toolchain` | `_format_env_toolchain()` | L1255 | 2 |
| `format_system_environment_rules` | `format_system_environment_rules()` | L1269 | 2 |
| `_task_completion_rules` | `_task_completion_rules()` | L1327 | 0 |
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L1392 | 0 |
| `_security_rules` | `_security_rules()` | L1424 | 0 |
| `_main_intro` | `_main_intro()` | L1445 | 4 |
| `_plan_intro` | `_plan_intro()` | L1462 | 4 |
| `_build_intro` | `_build_intro()` | L1475 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L1489 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L1510 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L1516 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L1528 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L1540 | 4 |
| `_append_project_context` | `_append_project_context()` | L1548 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L1561 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L1569 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L1581 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L1589 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L1595 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L1600 | 2 |
| `read_agents_file` | `read_agents_file()` | L1619 | 2 |
| `_resolve_context_dirs` | `_resolve_context_dirs()` | L1632 | 4 |
| `_is_same_inode` | `_is_same_inode()` | L1641 | 4 |
| `get_agents_context` | `get_agents_context()` | L1652 | 2 |
| `_clean_yaml_scalar` | `_clean_yaml_scalar()` | L1678 | 2 |
| `_parse_frontmatter_block` | `_parse_frontmatter_block()` | L1690 | 2 |
| `_first_body_summary_line` | `_first_body_summary_line()` | L1715 | 2 |
| `parse_skill_frontmatter` | `parse_skill_frontmatter()` | L1727 | 2 |
| `_scan_skills_dir` | `_scan_skills_dir()` | L1757 | 2 |
| `discover_skills` | `discover_skills()` | L1778 | 2 |
| `_sanitize_skill_field` | `_sanitize_skill_field()` | L1791 | 2 |
| `get_skills_context` | `get_skills_context()` | L1800 | 2 |
| `get_current_datetime_string` | `get_current_datetime_string()` | L1837 | 0 |
| `get_current_date_string` | `get_current_date_string()` | L1849 | 2 |
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L1860 | 8 |
| `_interrupt_now` | `_interrupt_now()` | L1916 | 4 |
| `begin_interrupt_watch` | `begin_interrupt_watch()` | L1920 | 2 |
| `end_interrupt_watch` | `end_interrupt_watch()` | L1943 | 4 |
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L1955 | 4 |
| `is_interrupted` | `is_interrupted()` | L1959 | 0 |
| `trigger_interrupt` | `trigger_interrupt()` | L1963 | 2 |
| `_read_watch_byte` | `_read_watch_byte()` | L1968 | 6 |
| `_consume_escape_sequence` | `_consume_escape_sequence()` | L1982 | 2 |
| `_handle_esc_byte` | `_handle_esc_byte()` | L1999 | 2 |
| `check_interrupt` | `check_interrupt()` | L2015 | 12 |
| `die_if_interrupted` | `die_if_interrupted()` | L2037 | 20 |
| `is_interrupt_error` | `is_interrupt_error()` | L2042 | 10 |
| `interruptible_sleep` | `interruptible_sleep()` | L2048 | 6 |
| `encode` | `encode()` | L2079 | 59 |
| `encode_string` | `encode_string()` | L2108 | 2 |
| `decode` | `decode()` | L2120 | 67 |
| `_skip_ws` | `_skip_ws()` | L2128 | 6 |
| `_decode_value` | `_decode_value()` | L2134 | 6 |
| `_decode_object` | `_decode_object()` | L2170 | 2 |
| `_decode_array` | `_decode_array()` | L2195 | 2 |
| `_decode_string` | `_decode_string()` | L2216 | 4 |
| `_is_tty_active` | `_is_tty_active()` | L2296 | 22 |
| `_has_request_body` | `_has_request_body()` | L2301 | 6 |
| `_read_and_unlink` | `_read_and_unlink()` | L2307 | 8 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L2323 | 10 |
| `_write_curl_config` | `_write_curl_config()` | L2341 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L2370 | 8 |
| `_run_curl_sync` | `_run_curl_sync()` | L2375 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L2382 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L2394 | 2 |
| `_execute_curl` | `_execute_curl()` | L2416 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L2448 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L2469 | 4 |
| `_call_api_once` | `_call_api_once()` | L2480 | 2 |
| `call_api` | `call_api()` | L2528 | 12 |
| `quote` | `quote()` | L2561 | 6 |
| `_stream_nonempty` | `_stream_nonempty()` | L2571 | 6 |
| `_write_stream_curl_config` | `_write_stream_curl_config()` | L2576 | 2 |
| `_exec_stream_curl_child` | `_exec_stream_curl_child()` | L2600 | 2 |
| `_terminate_stream_child` | `_terminate_stream_child()` | L2614 | 2 |
| `_create_stream_state` | `_create_stream_state()` | L2627 | 2 |
| `_is_stream_output_started` | `_is_stream_output_started()` | L2647 | 4 |
| `_sse_dispatch_event` | `_sse_dispatch_event()` | L2655 | 4 |
| `_sse_process_line` | `_sse_process_line()` | L2674 | 4 |
| `_stream_consume_sse_bytes` | `_stream_consume_sse_bytes()` | L2690 | 4 |
| `_parse_http_status_line` | `_parse_http_status_line()` | L2702 | 4 |
| `_is_intermediate_http_status` | `_is_intermediate_http_status()` | L2714 | 2 |
| `_stream_parse_headers` | `_stream_parse_headers()` | L2720 | 2 |
| `_stream_feed_bytes` | `_stream_feed_bytes()` | L2742 | 4 |
| `_stream_check_http_error` | `_stream_check_http_error()` | L2755 | 2 |
| `_stream_check_child_exit` | `_stream_check_child_exit()` | L2772 | 2 |
| `_stream_finish` | `_stream_finish()` | L2784 | 2 |
| `_maybe_update_stream_timer` | `_maybe_update_stream_timer()` | L2797 | 2 |
| `_normalize_stream_opts` | `_normalize_stream_opts()` | L2809 | 2 |
| `_read_pipe_chunk` | `_read_pipe_chunk()` | L2828 | 2 |
| `_normalize_wait_status` | `_normalize_wait_status()` | L2839 | 2 |
| `_read_stream_pipe` | `_read_stream_pipe()` | L2846 | 2 |
| `_run_stream_curl` | `_run_stream_curl()` | L2867 | 2 |
| `_cleanup_stream_resources` | `_cleanup_stream_resources()` | L2899 | 2 |
| `_record_stream_elapsed` | `_record_stream_elapsed()` | L2910 | 2 |
| `_call_api_stream_once` | `_call_api_stream_once()` | L2917 | 2 |
| `_stream_retry_wait` | `_stream_retry_wait()` | L2946 | 2 |
| `call_api_stream` | `call_api_stream()` | L2960 | 2 |
| `build_headers` | `build_headers()` | L2988 | 8 |
| `build_request` | `build_request()` | L3002 | 8 |
| `_merge_consecutive_anthropic_messages` | `_merge_consecutive_anthropic_messages()` | L3011 | 2 |
| `build_request_anthropic` | `build_request_anthropic()` | L3038 | 2 |
| `_gemini_content_part` | `_gemini_content_part()` | L3071 | 2 |
| `_gemini_message_parts` | `_gemini_message_parts()` | L3116 | 2 |
| `build_request_gemini` | `build_request_gemini()` | L3129 | 2 |
| `_clean_gemini_schema` | `_clean_gemini_schema()` | L3153 | 0 |
| `_gemini_thinking_config` | `_gemini_thinking_config()` | L3265 | 2 |
| `_schema_fix_booleans` | `_schema_fix_booleans()` | L3281 | 2 |
| `build_request_openai` | `build_request_openai()` | L3303 | 2 |
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L3372 | 4 |
| `parse_response` | `parse_response()` | L3393 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L3408 | 6 |
| `parse_response_openai` | `parse_response_openai()` | L3424 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L3455 | 2 |
| `_extract_thought_signature` | `_extract_thought_signature()` | L3465 | 4 |
| `_append_gemini_text_block` | `_append_gemini_text_block()` | L3475 | 4 |
| `parse_response_gemini` | `parse_response_gemini()` | L3488 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L3526 | 6 |
| `is_response_truncated` | `is_response_truncated()` | L3535 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L3560 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L3572 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L3590 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L3607 | 2 |
| `_stream_str` | `_stream_str()` | L3631 | 20 |
| `get_stream_api_url` | `get_stream_api_url()` | L3636 | 2 |
| `build_stream_request` | `build_stream_request()` | L3649 | 2 |
| `create_stream_parser` | `create_stream_parser()` | L3661 | 2 |
| `_emit_stream_callback` | `_emit_stream_callback()` | L3686 | 8 |
| `_merge_hash_defined` | `_merge_hash_defined()` | L3692 | 4 |
| `_anthropic_init_block` | `_anthropic_init_block()` | L3700 | 2 |
| `_anthropic_start_block` | `_anthropic_start_block()` | L3728 | 2 |
| `_anthropic_apply_delta` | `_anthropic_apply_delta()` | L3761 | 2 |
| `_anthropic_message_delta` | `_anthropic_message_delta()` | L3773 | 2 |
| `_feed_stream_anthropic` | `_feed_stream_anthropic()` | L3782 | 2 |
| `_finalize_stream_anthropic` | `_finalize_stream_anthropic()` | L3801 | 0 |
| `_gemini_apply_part` | `_gemini_apply_part()` | L3828 | 2 |
| `_feed_stream_gemini` | `_feed_stream_gemini()` | L3853 | 2 |
| `_finalize_stream_gemini` | `_finalize_stream_gemini()` | L3872 | 0 |
| `_openai_apply_single_tool_call` | `_openai_apply_single_tool_call()` | L3882 | 2 |
| `_openai_apply_delta` | `_openai_apply_delta()` | L3900 | 2 |
| `_feed_stream_openai` | `_feed_stream_openai()` | L3919 | 2 |
| `_finalize_stream_openai` | `_finalize_stream_openai()` | L3936 | 0 |
| `feed_stream_event` | `feed_stream_event()` | L3974 | 2 |
| `finalize_stream_parser` | `finalize_stream_parser()` | L3990 | 2 |
| `_finish_thinking_line` | `_finish_thinking_line()` | L3997 | 4 |
| `_stream_elapsed_secs` | `_stream_elapsed_secs()` | L4003 | 2 |
| `_run_buffered_turn` | `_run_buffered_turn()` | L4009 | 2 |
| `_run_streaming_turn` | `_run_streaming_turn()` | L4020 | 2 |
| `fetch_models` | `fetch_models()` | L4069 | 2 |
| `_fetch_models_anthropic` | `_fetch_models_anthropic()` | L4101 | 2 |
| `_fetch_models_gemini` | `_fetch_models_gemini()` | L4133 | 2 |
| `_fetch_models_openai` | `_fetch_models_openai()` | L4176 | 2 |
| `gemini_key_setup` | `gemini_key_setup()` | L4224 | 2 |
| `_validate_gemini_key` | `_validate_gemini_key()` | L4311 | 0 |
| `_maybe_save_gemini_key` | `_maybe_save_gemini_key()` | L4347 | 0 |
| `_normalize_models` | `_normalize_models()` | L4390 | 2 |
| `_select_model_nontty` | `_select_model_nontty()` | L4407 | 2 |
| `_read_menu_key` | `_read_menu_key()` | L4431 | 4 |
| `_render_menu_lines` | `_render_menu_lines()` | L4489 | 2 |
| `select_model_interactive` | `select_model_interactive()` | L4530 | 2 |
| `get_sessions_dir` | `get_sessions_dir()` | L4667 | 18 |
| `get_max_saved_sessions` | `get_max_saved_sessions()` | L4675 | 2 |
| `is_valid_session_id` | `is_valid_session_id()` | L4683 | 10 |
| `atomic_write_file` | `atomic_write_file()` | L4693 | 4 |
| `_read_file_utf8` | `_read_file_utf8()` | L4727 | 6 |
| `_count_user_turns_from_messages` | `_count_user_turns_from_messages()` | L4736 | 2 |
| `_extract_session_index_entry` | `_extract_session_index_entry()` | L4759 | 4 |
| `save_sessions_index` | `save_sessions_index()` | L4778 | 6 |
| `rebuild_sessions_index` | `rebuild_sessions_index()` | L4787 | 2 |
| `load_sessions_index` | `load_sessions_index()` | L4823 | 10 |
| `_prune_old_sessions` | `_prune_old_sessions()` | L4842 | 2 |
| `save_session` | `save_session()` | L4859 | 10 |
| `load_session` | `load_session()` | L4925 | 6 |
| `delete_session` | `delete_session()` | L4941 | 2 |
| `list_sessions` | `list_sessions()` | L4958 | 2 |
| `_resolve_result` | `_resolve_result()` | L4984 | 2 |
| `resolve_session_id` | `resolve_session_id()` | L4996 | 6 |
| `get_current_model` | `get_current_model()` | L5064 | 2 |
| `get_current_provider` | `get_current_provider()` | L5068 | 2 |
| `get_current_api_url` | `get_current_api_url()` | L5072 | 2 |
| `get_auto_mode` | `get_auto_mode()` | L5076 | 2 |
| `set_auto_mode` | `set_auto_mode()` | L5080 | 4 |
| `get_max_tokens` | `get_max_tokens()` | L5086 | 2 |
| `set_max_tokens` | `set_max_tokens()` | L5090 | 2 |
| `_default_session_stats` | `_default_session_stats()` | L5101 | 6 |
| `get_session_stats` | `get_session_stats()` | L5116 | 14 |
| `record_session_api_usage` | `record_session_api_usage()` | L5126 | 6 |
| `record_session_tool_call` | `record_session_tool_call()` | L5145 | 4 |
| `record_session_subagent_call` | `record_session_subagent_call()` | L5158 | 2 |
| `generate_session_id` | `generate_session_id()` | L5168 | 4 |
| `init_session` | `init_session()` | L5187 | 6 |
| `get_current_session` | `get_current_session()` | L5208 | 6 |
| `archive_session` | `archive_session()` | L5213 | 2 |
| `handle_new_command` | `handle_new_command()` | L5221 | 2 |
| `show_help` | `show_help()` | L5235 | 2 |
| `handle_ctx_command` | `handle_ctx_command()` | L5257 | 2 |
| `handle_auto_command` | `handle_auto_command()` | L5282 | 2 |
| `handle_manual_command` | `handle_manual_command()` | L5290 | 2 |
| `handle_models_command` | `handle_models_command()` | L5298 | 2 |
| `handle_stats_command` | `handle_stats_command()` | L5325 | 2 |
| `handle_sysinfo_command` | `handle_sysinfo_command()` | L5340 | 2 |
| `_session_scratch_base_dir` | `_session_scratch_base_dir()` | L5350 | 2 |
| `get_session_scratch_dir` | `get_session_scratch_dir()` | L5355 | 2 |
| `compact_tool_result_content` | `compact_tool_result_content()` | L5369 | 2 |
| `estimate_session_chars` | `estimate_session_chars()` | L5425 | 4 |
| `_find_user_turn_indices` | `_find_user_turn_indices()` | L5451 | 4 |
| `count_user_turns` | `count_user_turns()` | L5477 | 6 |
| `count_assistant_turns` | `count_assistant_turns()` | L5485 | 2 |
| `compact_session_history` | `compact_session_history()` | L5498 | 4 |
| `auto_compact_session_if_needed` | `auto_compact_session_if_needed()` | L5560 | 2 |
| `handle_compact_command` | `handle_compact_command()` | L5585 | 2 |
| `_sanitize_session_title` | `_sanitize_session_title()` | L5612 | 6 |
| `sanitize_session_title` | `sanitize_session_title()` | L5626 | 0 |
| `_generate_fallback_title` | `_generate_fallback_title()` | L5630 | 2 |
| `_extract_first_user_prompt` | `_extract_first_user_prompt()` | L5641 | 2 |
| `_has_assistant_message` | `_has_assistant_message()` | L5660 | 2 |
| `generate_and_set_session_title` | `generate_and_set_session_title()` | L5669 | 4 |
| `generate_session_title` | `generate_session_title()` | L5741 | 0 |
| `switch_to_session` | `switch_to_session()` | L5745 | 4 |
| `delete_session_command` | `delete_session_command()` | L5790 | 2 |
| `handle_session_command` | `handle_session_command()` | L5822 | 2 |
| `_normalize_path` | `_normalize_path()` | L5855 | 2 |
| `get_recent_sessions` | `get_recent_sessions()` | L5862 | 2 |
| `_format_session_menu_row` | `_format_session_menu_row()` | L5896 | 4 |
| `select_session_nontty` | `select_session_nontty()` | L5929 | 2 |
| `_render_session_menu_lines` | `_render_session_menu_lines()` | L5977 | 2 |
| `select_session_interactive` | `select_session_interactive()` | L6046 | 2 |
| `handle_sessions_command` | `handle_sessions_command()` | L6184 | 2 |
| `get_hooks_dir` | `get_hooks_dir()` | L6257 | 2 |
| `hook_script_path` | `hook_script_path()` | L6264 | 2 |
| `hook_warn` | `hook_warn()` | L6270 | 2 |
| `_hook_timeout` | `_hook_timeout()` | L6275 | 2 |
| `_hook_disabled` | `_hook_disabled()` | L6280 | 2 |
| `_hook_stat_problem` | `_hook_stat_problem()` | L6287 | 2 |
| `_hook_unsafe_reason` | `_hook_unsafe_reason()` | L6294 | 2 |
| `hook_path_is_safe` | `hook_path_is_safe()` | L6308 | 2 |
| `_hook_build_payload` | `_hook_build_payload()` | L6315 | 2 |
| `_hook_env` | `_hook_env()` | L6334 | 2 |
| `_hook_write_file` | `_hook_write_file()` | L6348 | 2 |
| `_hook_slurp` | `_hook_slurp()` | L6356 | 2 |
| `_hook_exec_child` | `_hook_exec_child()` | L6372 | 2 |
| `_hook_wait` | `_hook_wait()` | L6383 | 2 |
| `_hook_collect` | `_hook_collect()` | L6396 | 2 |
| `_hook_spawn_and_wait` | `_hook_spawn_and_wait()` | L6407 | 2 |
| `_hook_run_process` | `_hook_run_process()` | L6421 | 2 |
| `_hook_new_result` | `_hook_new_result()` | L6431 | 6 |
| `_hook_add_warning` | `_hook_add_warning()` | L6440 | 8 |
| `_hook_error_result` | `_hook_error_result()` | L6445 | 4 |
| `_hook_clean_context` | `_hook_clean_context()` | L6454 | 2 |
| `_hook_trim` | `_hook_trim()` | L6463 | 4 |
| `_hook_apply_block` | `_hook_apply_block()` | L6472 | 2 |
| `_hook_apply_fields` | `_hook_apply_fields()` | L6496 | 2 |
| `_hook_parse_stdout` | `_hook_parse_stdout()` | L6508 | 2 |
| `_hook_parse_result` | `_hook_parse_result()` | L6516 | 2 |
| `_hook_skipped` | `_hook_skipped()` | L6538 | 2 |
| `_hook_execute` | `_hook_execute()` | L6546 | 2 |
| `run_hook` | `run_hook()` | L6556 | 10 |
| `hook_pre_tool_use` | `hook_pre_tool_use()` | L6570 | 2 |
| `hook_post_tool_use` | `hook_post_tool_use()` | L6580 | 2 |
| `hook_user_prompt_submit` | `hook_user_prompt_submit()` | L6592 | 2 |
| `_hook_in_subagent` | `_hook_in_subagent()` | L6602 | 4 |
| `hook_session_start` | `hook_session_start()` | L6606 | 8 |
| `hook_session_end` | `hook_session_end()` | L6616 | 8 |
| `_ensure_parent_dir` | `_ensure_parent_dir()` | L6627 | 2 |
| `_slice_file_lines` | `_slice_file_lines()` | L6639 | 2 |
| `_tool_read_file` | `_tool_read_file()` | L6650 | 0 |
| `_tool_write_file` | `_tool_write_file()` | L6665 | 0 |
| `_count_substring_occurrences` | `_count_substring_occurrences()` | L6682 | 2 |
| `_find_target_in_raw` | `_find_target_in_raw()` | L6693 | 2 |
| `_replace_non_overlapping` | `_replace_non_overlapping()` | L6705 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L6714 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L6741 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L6749 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L6759 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L6782 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L6791 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L6808 | 2 |
| `_read_utf8_lines` | `_read_utf8_lines()` | L6828 | 2 |
| `_first_defined_param` | `_first_defined_param()` | L6836 | 2 |
| `_validate_target_edit_params` | `_validate_target_edit_params()` | L6844 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L6852 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L6885 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L6903 | 2 |
| `_tool_grep` | `_tool_grep()` | L6929 | 0 |
| `_tool_glob` | `_tool_glob()` | L7009 | 0 |
| `_shell_hires_time` | `_shell_hires_time()` | L7062 | 4 |
| `_kill_process_tree` | `_kill_process_tree()` | L7066 | 4 |
| `_truncate_output` | `_truncate_output()` | L7078 | 4 |
| `_slurp_temp_output` | `_slurp_temp_output()` | L7094 | 2 |
| `_execute_shell_fallback` | `_execute_shell_fallback()` | L7112 | 2 |
| `_should_show_shell_timer` | `_should_show_shell_timer()` | L7136 | 2 |
| `_clear_shell_timer` | `_clear_shell_timer()` | L7143 | 2 |
| `_update_shell_timer` | `_update_shell_timer()` | L7149 | 2 |
| `_wait_forked_child` | `_wait_forked_child()` | L7157 | 4 |
| `_execute_shell_command` | `_execute_shell_command()` | L7193 | 2 |
| `_tool_run_shell` | `_tool_run_shell()` | L7225 | 0 |
| `_tool_fetch_url` | `_tool_fetch_url()` | L7245 | 0 |
| `_parse_positive_int` | `_parse_positive_int()` | L7344 | 2 |
| `doom_loop_thresholds` | `doom_loop_thresholds()` | L7353 | 2 |
| `doom_loop_init` | `doom_loop_init()` | L7360 | 4 |
| `doom_loop_signature` | `doom_loop_signature()` | L7373 | 2 |
| `doom_loop_record` | `doom_loop_record()` | L7380 | 4 |
| `doom_loop_warning_note` | `doom_loop_warning_note()` | L7398 | 4 |
| `doom_loop_block_message` | `doom_loop_block_message()` | L7406 | 4 |
| `doom_loop_skip_message` | `doom_loop_skip_message()` | L7412 | 4 |
| `confirm` | `confirm()` | L7560 | 8 |
| `confirm_tool` | `confirm_tool()` | L7569 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L7583 | 2 |
| `format_tool_result` | `format_tool_result()` | L7612 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L7625 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L7633 | 0 |
| `run_tool` | `run_tool()` | L7651 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L7667 | 2 |
| `_normalize_subagent_type` | `_normalize_subagent_type()` | L7682 | 2 |
| `_resolve_subagent_model` | `_resolve_subagent_model()` | L7687 | 2 |
| `_extract_subagent_turn_blocks` | `_extract_subagent_turn_blocks()` | L7700 | 2 |
| `_build_subagent_continuation_prompt` | `_build_subagent_continuation_prompt()` | L7715 | 2 |
| `_execute_subagent_tool_call` | `_execute_subagent_tool_call()` | L7722 | 2 |
| `_subagent_tree_notice` | `_subagent_tree_notice()` | L7734 | 2 |
| `_run_subagent_tool_calls` | `_run_subagent_tool_calls()` | L7741 | 2 |
| `_finish_subagent_with_status` | `_finish_subagent_with_status()` | L7784 | 4 |
| `_handle_subagent_error` | `_handle_subagent_error()` | L7791 | 2 |
| `_fetch_subagent_turn` | `_fetch_subagent_turn()` | L7797 | 2 |
| `_finalize_subagent_text` | `_finalize_subagent_text()` | L7819 | 2 |
| `_format_subagent_max_turns_summary` | `_format_subagent_max_turns_summary()` | L7825 | 2 |
| `_can_continue_subagent` | `_can_continue_subagent()` | L7831 | 2 |
| `_inject_subagent_turn_warning` | `_inject_subagent_turn_warning()` | L7839 | 2 |
| `run_subagent` | `run_subagent()` | L7847 | 2 |
| `get_mcp_config_path` | `get_mcp_config_path()` | L7954 | 4 |
| `_normalize_mcp_headers` | `_normalize_mcp_headers()` | L7975 | 2 |
| `_trim_mcp_scalar` | `_trim_mcp_scalar()` | L7996 | 6 |
| `_parse_stdio_server_entry` | `_parse_stdio_server_entry()` | L8005 | 2 |
| `_parse_mcp_server_entry` | `_parse_mcp_server_entry()` | L8034 | 2 |
| `parse_mcp_config` | `parse_mcp_config()` | L8070 | 2 |
| `mcp_read_file` | `mcp_read_file()` | L8096 | 2 |
| `load_mcp_config` | `load_mcp_config()` | L8113 | 4 |
| `_serialize_mcp_server_entry` | `_serialize_mcp_server_entry()` | L8165 | 2 |
| `save_mcp_config` | `save_mcp_config()` | L8192 | 4 |
| `_mcp_client_info` | `_mcp_client_info()` | L8236 | 4 |
| `mcp_build_meta` | `mcp_build_meta()` | L8244 | 4 |
| `_mcp_should_attach_meta` | `_mcp_should_attach_meta()` | L8257 | 2 |
| `mcp_build_request` | `mcp_build_request()` | L8270 | 18 |
| `mcp_build_notification` | `mcp_build_notification()` | L8293 | 2 |
| `mcp_build_discover_request` | `mcp_build_discover_request()` | L8306 | 2 |
| `mcp_build_init_request` | `mcp_build_init_request()` | L8316 | 2 |
| `mcp_build_init_notification` | `mcp_build_init_notification()` | L8332 | 2 |
| `mcp_build_tools_list_request` | `mcp_build_tools_list_request()` | L8337 | 0 |
| `mcp_build_tools_call_request` | `mcp_build_tools_call_request()` | L8344 | 2 |
| `mcp_build_tasks_get_request` | `mcp_build_tasks_get_request()` | L8353 | 2 |
| `mcp_build_tasks_cancel_request` | `mcp_build_tasks_cancel_request()` | L8360 | 2 |
| `mcp_build_tasks_update_request` | `mcp_build_tasks_update_request()` | L8367 | 2 |
| `mcp_build_skills_list_request` | `mcp_build_skills_list_request()` | L8376 | 0 |
| `mcp_build_resources_read_request` | `mcp_build_resources_read_request()` | L8383 | 2 |
| `_mcp_extract_sse_data` | `_mcp_extract_sse_data()` | L8390 | 4 |
| `mcp_parse_response` | `mcp_parse_response()` | L8407 | 0 |
| `mcp_normalize_tool_schema` | `mcp_normalize_tool_schema()` | L8446 | 2 |
| `mcp_normalize_tool` | `mcp_normalize_tool()` | L8471 | 2 |
| `_mcp_get_curl` | `_mcp_get_curl()` | L8501 | 2 |
| `_mcp_get_cacert` | `_mcp_get_cacert()` | L8510 | 2 |
| `_mcp_quote` | `_mcp_quote()` | L8519 | 0 |
| `_mcp_extract_method` | `_mcp_extract_method()` | L8526 | 2 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L8536 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L8546 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L8580 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L8604 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L8623 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L8694 | 2 |
| `_mcp_is_stdio_server` | `_mcp_is_stdio_server()` | L8848 | 10 |
| `mcp_transport_send` | `mcp_transport_send()` | L8860 | 14 |
| `_mcp_stdio_resolve_server` | `_mcp_stdio_resolve_server()` | L8875 | 8 |
| `_mcp_stdio_close_handle` | `_mcp_stdio_close_handle()` | L8884 | 4 |
| `_mcp_stdio_reap_pid` | `_mcp_stdio_reap_pid()` | L8892 | 2 |
| `mcp_stdio_close` | `mcp_stdio_close()` | L8916 | 8 |
| `_mcp_stdio_exec_child` | `_mcp_stdio_exec_child()` | L8934 | 2 |
| `_mcp_stdio_close_fhs` | `_mcp_stdio_close_fhs()` | L8975 | 2 |
| `mcp_stdio_spawn` | `mcp_stdio_spawn()` | L8981 | 2 |
| `_mcp_stdio_now` | `_mcp_stdio_now()` | L9030 | 2 |
| `_mcp_stdio_make_error` | `_mcp_stdio_make_error()` | L9034 | 6 |
| `_mcp_stdio_return_error` | `_mcp_stdio_return_error()` | L9043 | 2 |
| `_mcp_stdio_encode_payload` | `_mcp_stdio_encode_payload()` | L9050 | 4 |
| `_mcp_stdio_write_line` | `_mcp_stdio_write_line()` | L9068 | 4 |
| `_mcp_stdio_drain_stderr` | `_mcp_stdio_drain_stderr()` | L9091 | 4 |
| `_mcp_stdio_drain_available_stderr` | `_mcp_stdio_drain_available_stderr()` | L9109 | 4 |
| `_mcp_stdio_stderr_suffix` | `_mcp_stdio_stderr_suffix()` | L9126 | 6 |
| `_mcp_stdio_extract_line` | `_mcp_stdio_extract_line()` | L9139 | 2 |
| `_mcp_stdio_handle_server_request` | `_mcp_stdio_handle_server_request()` | L9151 | 2 |
| `_mcp_stdio_process_buffered_lines` | `_mcp_stdio_process_buffered_lines()` | L9176 | 2 |
| `_mcp_stdio_poll_once` | `_mcp_stdio_poll_once()` | L9195 | 2 |
| `_mcp_stdio_wait_response` | `_mcp_stdio_wait_response()` | L9230 | 2 |
| `mcp_stdio_send` | `mcp_stdio_send()` | L9258 | 2 |
| `mcp_unregister_server_tools` | `mcp_unregister_server_tools()` | L9318 | 4 |
| `mcp_unregister_server_skills` | `mcp_unregister_server_skills()` | L9347 | 4 |
| `mcp_disconnect_server` | `mcp_disconnect_server()` | L9359 | 6 |
| `mcp_disconnect_all` | `mcp_disconnect_all()` | L9375 | 2 |
| `_mcp_fetch_paginated` | `_mcp_fetch_paginated()` | L9383 | 4 |
| `_mcp_fetch_server_tools` | `_mcp_fetch_server_tools()` | L9413 | 2 |
| `_mcp_cap_enabled` | `_mcp_cap_enabled()` | L9418 | 2 |
| `_mcp_server_supports_skills` | `_mcp_server_supports_skills()` | L9426 | 2 |
| `_mcp_fetch_server_skills` | `_mcp_fetch_server_skills()` | L9446 | 2 |
| `_mcp_extract_error_msg` | `_mcp_extract_error_msg()` | L9451 | 14 |
| `_mcp_apply_handshake_metadata` | `_mcp_apply_handshake_metadata()` | L9460 | 4 |
| `_mcp_is_discover_unsupported` | `_mcp_is_discover_unsupported()` | L9478 | 2 |
| `_mcp_handshake_1x` | `_mcp_handshake_1x()` | L9496 | 2 |
| `_mcp_handshake` | `_mcp_handshake()` | L9514 | 2 |
| `mcp_connect_server` | `mcp_connect_server()` | L9540 | 6 |
| `_mcp_format_content_item` | `_mcp_format_content_item()` | L9617 | 2 |
| `mcp_format_call_result` | `mcp_format_call_result()` | L9644 | 6 |
| `_mcp_poll_interval_sec` | `_mcp_poll_interval_sec()` | L9678 | 2 |
| `_mcp_format_task_terminal` | `_mcp_format_task_terminal()` | L9688 | 2 |
| `_mcp_coerce_elicit_value` | `_mcp_coerce_elicit_value()` | L9711 | 2 |
| `_mcp_prompt_form_field` | `_mcp_prompt_form_field()` | L9737 | 2 |
| `_mcp_elicit_form` | `_mcp_elicit_form()` | L9768 | 2 |
| `_mcp_elicit_url` | `_mcp_elicit_url()` | L9788 | 2 |
| `mcp_handle_elicitation` | `mcp_handle_elicitation()` | L9803 | 4 |
| `_mcp_cancel_task` | `_mcp_cancel_task()` | L9826 | 2 |
| `_mcp_poll_task` | `_mcp_poll_task()` | L9834 | 2 |
| `mcp_execute_tool` | `mcp_execute_tool()` | L9892 | 2 |
| `_mcp_format_resource_result` | `_mcp_format_resource_result()` | L9935 | 2 |
| `mcp_read_resource` | `mcp_read_resource()` | L9959 | 2 |
| `mcp_init_all` | `mcp_init_all()` | L9994 | 2 |
| `_mcp_cmd_help` | `_mcp_cmd_help()` | L10012 | 2 |
| `_mcp_format_server_proto` | `_mcp_format_server_proto()` | L10026 | 2 |
| `_mcp_format_named_count` | `_mcp_format_named_count()` | L10036 | 2 |
| `_mcp_format_server_target` | `_mcp_format_server_target()` | L10045 | 2 |
| `_mcp_cmd_list` | `_mcp_cmd_list()` | L10059 | 2 |
| `_mcp_tokenize_args` | `_mcp_tokenize_args()` | L10088 | 2 |
| `_mcp_parse_http_headers` | `_mcp_parse_http_headers()` | L10123 | 2 |
| `_mcp_parse_stdio_add_tokens` | `_mcp_parse_stdio_add_tokens()` | L10142 | 2 |
| `_mcp_print_add_usage` | `_mcp_print_add_usage()` | L10191 | 2 |
| `_mcp_cmd_add` | `_mcp_cmd_add()` | L10197 | 2 |
| `_mcp_cmd_remove` | `_mcp_cmd_remove()` | L10260 | 2 |
| `_mcp_cmd_refresh` | `_mcp_cmd_refresh()` | L10283 | 2 |
| `_mcp_cmd_skills` | `_mcp_cmd_skills()` | L10303 | 2 |
| `handle_mcp_command` | `handle_mcp_command()` | L10325 | 2 |
| `_has_hires_time` | `_has_hires_time()` | L10363 | 2 |
| `_hires_time` | `_hires_time()` | L10364 | 4 |
| `_debug_log` | `_debug_log()` | L10372 | 16 |
| `_utf8_char_len` | `_utf8_char_len()` | L10395 | 8 |
| `_char_width` | `_char_width()` | L10406 | 8 |
| `_display_width_chars` | `_display_width_chars()` | L10419 | 4 |
| `_display_width` | `_display_width()` | L10428 | 0 |
| `_consume_term_resized` | `_consume_term_resized()` | L10441 | 4 |
| `_term_size` | `_term_size()` | L10454 | 8 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L10476 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L10480 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L10504 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L10544 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L10560 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L10592 | 4 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L10604 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L10613 | 2 |
| `_advance_cell` | `_advance_cell()` | L10643 | 4 |
| `_walk_cells` | `_walk_cells()` | L10651 | 4 |
| `_walk_position` | `_walk_position()` | L10659 | 6 |
| `_wrap_editor_text` | `_wrap_editor_text()` | L10670 | 2 |
| `_cursor_positions` | `_cursor_positions()` | L10697 | 2 |
| `_move_cursor_vertical` | `_move_cursor_vertical()` | L10718 | 2 |
| `_decode_kitty_u` | `_decode_kitty_u()` | L10751 | 2 |
| `_decode_csi_key` | `_decode_csi_key()` | L10763 | 2 |
| `_can_use_extended_keys` | `_can_use_extended_keys()` | L10775 | 4 |
| `_enable_extended_keys` | `_enable_extended_keys()` | L10784 | 2 |
| `_disable_extended_keys` | `_disable_extended_keys()` | L10791 | 2 |
| `_utf8_prev_pos` | `_utf8_prev_pos()` | L10807 | 4 |
| `_editor_headroom` | `_editor_headroom()` | L10815 | 2 |
| `_editor_redraw` | `_editor_redraw()` | L10837 | 14 |
| `_editor_finish_line` | `_editor_finish_line()` | L10865 | 4 |
| `_editor_handle_resize` | `_editor_handle_resize()` | L10873 | 2 |
| `_editor_read_raw_byte` | `_editor_read_raw_byte()` | L10881 | 2 |
| `_editor_read_byte` | `_editor_read_byte()` | L10900 | 10 |
| `_editor_read_csi` | `_editor_read_csi()` | L10914 | 2 |
| `_editor_move_vertical` | `_editor_move_vertical()` | L10932 | 2 |
| `_act_submit` | `_act_submit()` | L10958 | 0 |
| `_act_ctrl_c` | `_act_ctrl_c()` | L10964 | 0 |
| `_act_ctrl_d` | `_act_ctrl_d()` | L10970 | 0 |
| `_act_newline` | `_act_newline()` | L10977 | 0 |
| `_act_backspace` | `_act_backspace()` | L10985 | 0 |
| `_act_delete` | `_act_delete()` | L10995 | 0 |
| `_act_esc` | `_act_esc()` | L11003 | 0 |
| `_editor_apply_action` | `_editor_apply_action()` | L11031 | 6 |
| `_editor_move_horizontal` | `_editor_move_horizontal()` | L11037 | 2 |
| `_editor_handle_csi` | `_editor_handle_csi()` | L11048 | 2 |
| `_editor_handle_escape` | `_editor_handle_escape()` | L11062 | 2 |
| `_editor_try_fast_append` | `_editor_try_fast_append()` | L11072 | 2 |
| `_editor_insert_char` | `_editor_insert_char()` | L11084 | 2 |
| `_editor_print_prompt` | `_editor_print_prompt()` | L11102 | 2 |
| `_editor_init_state` | `_editor_init_state()` | L11113 | 2 |
| `_editor_dispatch_byte` | `_editor_dispatch_byte()` | L11131 | 2 |
| `_editor_run_loop` | `_editor_run_loop()` | L11146 | 2 |
| `read_line_interactive` | `read_line_interactive()` | L11164 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L11202 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L11209 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L11214 | 4 |
| `_visible_width` | `_visible_width()` | L11256 | 8 |
| `_get_markdown_term_cols` | `_get_markdown_term_cols()` | L11265 | 2 |
| `_sum_widths` | `_sum_widths()` | L11279 | 2 |
| `_lock_narrow_columns` | `_lock_narrow_columns()` | L11286 | 2 |
| `_balance_col_remainder` | `_balance_col_remainder()` | L11306 | 2 |
| `_distribute_wide_columns` | `_distribute_wide_columns()` | L11335 | 2 |
| `_allocate_table_col_widths` | `_allocate_table_col_widths()` | L11350 | 2 |
| `_update_active_sgr` | `_update_active_sgr()` | L11366 | 2 |
| `_break_long_token` | `_break_long_token()` | L11376 | 2 |
| `_wrap_words_raw` | `_wrap_words_raw()` | L11405 | 2 |
| `_wrap_table_cell` | `_wrap_table_cell()` | L11444 | 4 |
| `_split_table_row` | `_split_table_row()` | L11462 | 2 |
| `_parse_table_alignment` | `_parse_table_alignment()` | L11470 | 2 |
| `_align_cell` | `_align_cell()` | L11489 | 4 |
| `_format_table_row_cells` | `_format_table_row_cells()` | L11506 | 2 |
| `_render_wrapped_grid_row` | `_render_wrapped_grid_row()` | L11522 | 2 |
| `_collect_table_metrics` | `_collect_table_metrics()` | L11544 | 2 |
| `_resolve_card_headers` | `_resolve_card_headers()` | L11561 | 2 |
| `_render_markdown_table_cards` | `_render_markdown_table_cards()` | L11573 | 2 |
| `_max_row_cols` | `_max_row_cols()` | L11603 | 2 |
| `_assemble_grid_table` | `_assemble_grid_table()` | L11612 | 2 |
| `_render_markdown_table` | `_render_markdown_table()` | L11627 | 2 |
| `_md_color` | `_md_color()` | L11650 | 18 |
| `_format_link_span` | `_format_link_span()` | L11655 | 2 |
| `format_inline_markdown` | `format_inline_markdown()` | L11663 | 10 |
| `_format_header_line` | `_format_header_line()` | L11700 | 2 |
| `_format_blockquote_line` | `_format_blockquote_line()` | L11719 | 2 |
| `_format_list_line` | `_format_list_line()` | L11730 | 2 |
| `_format_block_line` | `_format_block_line()` | L11755 | 4 |
| `_format_code_block_line` | `_format_code_block_line()` | L11784 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L11791 | 4 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L11799 | 4 |
| `render_markdown` | `render_markdown()` | L11806 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L11840 | 0 |
| `create_markdown_stream` | `create_markdown_stream()` | L11883 | 2 |
| `_markdown_stream_emit_lines` | `_markdown_stream_emit_lines()` | L11897 | 4 |
| `_markdown_stream_flush_table` | `_markdown_stream_flush_table()` | L11905 | 4 |
| `_markdown_stream_process_line` | `_markdown_stream_process_line()` | L11913 | 4 |
| `_markdown_stream_normalize_chunk` | `_markdown_stream_normalize_chunk()` | L11937 | 2 |
| `markdown_stream_push` | `markdown_stream_push()` | L11951 | 2 |
| `markdown_stream_flush` | `markdown_stream_flush()` | L11964 | 2 |
| `extract_basename` | `extract_basename()` | L11983 | 6 |
| `truncate_text` | `truncate_text()` | L11994 | 14 |
| `_format_line_range` | `_format_line_range()` | L12009 | 4 |
| `_summary_file_base` | `_summary_file_base()` | L12024 | 6 |
| `_summary_read_file` | `_summary_read_file()` | L12030 | 0 |
| `_summary_write_file` | `_summary_write_file()` | L12036 | 0 |
| `_summary_edit_file` | `_summary_edit_file()` | L12044 | 0 |
| `_summary_run_shell` | `_summary_run_shell()` | L12057 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L12063 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L12069 | 4 |
| `_summary_grep` | `_summary_grep()` | L12079 | 0 |
| `_summary_glob` | `_summary_glob()` | L12080 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L12082 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L12087 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L12097 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L12103 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L12127 | 4 |
| `format_tool_call` | `format_tool_call()` | L12137 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L12147 | 2 |
| `_format_dim_status` | `_format_dim_status()` | L12152 | 6 |
| `format_thinking_status` | `format_thinking_status()` | L12161 | 6 |
| `format_running_status` | `format_running_status()` | L12167 | 2 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L12173 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L12178 | 12 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L12185 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L12193 | 4 |
| `startup_status_step` | `startup_status_step()` | L12200 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L12209 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L12218 | 2 |
| `format_retry_status` | `format_retry_status()` | L12230 | 4 |
| `_format_dim_line` | `_format_dim_line()` | L12235 | 4 |
| `format_doom_loop_warning` | `format_doom_loop_warning()` | L12244 | 4 |
| `format_doom_loop_stop` | `format_doom_loop_stop()` | L12254 | 4 |
| `format_subagent_start` | `format_subagent_start()` | L12263 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L12273 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L12282 | 4 |
| `show_banner` | `show_banner()` | L12291 | 2 |
| `format_duration` | `format_duration()` | L12362 | 2 |
| `format_number_comma` | `format_number_comma()` | L12384 | 8 |
| `_format_stats_header` | `_format_stats_header()` | L12397 | 2 |
| `_format_stats_activity` | `_format_stats_activity()` | L12424 | 2 |
| `_format_stats_tokens` | `_format_stats_tokens()` | L12444 | 2 |
| `_format_stats_tools` | `_format_stats_tools()` | L12469 | 2 |
| `_format_stats_compaction` | `_format_stats_compaction()` | L12491 | 2 |
| `format_session_stats` | `format_session_stats()` | L12506 | 2 |
| `_extract_message_text_preview` | `_extract_message_text_preview()` | L12524 | 2 |
| `_find_recent_session_exchanges` | `_find_recent_session_exchanges()` | L12551 | 2 |
| `format_session_resume_summary` | `format_session_resume_summary()` | L12594 | 4 |
| `_decode_cli_utf8` | `_decode_cli_utf8()` | L12645 | 2 |
| `_consume_cli_value` | `_consume_cli_value()` | L12653 | 2 |
| `parse_cli_args` | `parse_cli_args()` | L12663 | 2 |
| `_activate_resumed_session` | `_activate_resumed_session()` | L12694 | 2 |
| `_find_latest_cwd_session_id` | `_find_latest_cwd_session_id()` | L12706 | 2 |
| `init_startup_session` | `init_startup_session()` | L12715 | 2 |
| `run_prompt_mode` | `run_prompt_mode()` | L12755 | 2 |
| `handle_openai_switch` | `handle_openai_switch()` | L12774 | 2 |
| `init_application` | `init_application()` | L12859 | 2 |
| `complete_interrupted_tool_results` | `complete_interrupted_tool_results()` | L12939 | 6 |
| `_handle_request_interrupt` | `_handle_request_interrupt()` | L12963 | 2 |
| `_execute_response_blocks` | `_execute_response_blocks()` | L12977 | 2 |
| `run_request_loop` | `run_request_loop()` | L13026 | 2 |
| `execute_user_turn` | `execute_user_turn()` | L13087 | 2 |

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
| `env_lookup` | `env_lookup()` | L39 | 70 |
| `parse_context_size` | `parse_context_size()` | L59 | 6 |
| `format_context_size` | `format_context_size()` | L78 | 2 |
| `init_max_tokens` | `init_max_tokens()` | L94 | 2 |
| `get_max_retries` | `get_max_retries()` | L108 | 6 |
| `get_retry_delay` | `get_retry_delay()` | L117 | 6 |
| `init_retry_config` | `init_retry_config()` | L136 | 2 |
| `get_env_file_path` | `get_env_file_path()` | L145 | 10 |
| `load_env_file` | `load_env_file()` | L152 | 2 |
| `normalize_openai_endpoint` | `normalize_openai_endpoint()` | L176 | 2 |
| `save_env_vars` | `save_env_vars()` | L190 | 2 |
| `cursor_hide` | `cursor_hide()` | L256 | 8 |
| `cursor_show` | `cursor_show()` | L262 | 16 |
| `is_streaming_enabled` | `is_streaming_enabled()` | L284 | 2 |
| `configure_provider` | `configure_provider()` | L335 | 6 |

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
| `is_interrupt_watch_active` | `is_interrupt_watch_active()` | L52 | 4 |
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
| `encode` | `encode()` | L7 | 59 |
| `encode_string` | `encode_string()` | L36 | 2 |
| `decode` | `decode()` | L48 | 67 |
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
| `run_request_loop` | `run_request_loop()` | L255 | 2 |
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
| `_format_block_line` | `_format_block_line()` | L108 | 4 |
| `_format_code_block_line` | `_format_code_block_line()` | L137 | 0 |
| `_format_code_fence_header` | `_format_code_fence_header()` | L144 | 4 |
| `_flush_markdown_table_buf` | `_flush_markdown_table_buf()` | L152 | 4 |
| `render_markdown` | `render_markdown()` | L159 | 4 |
| `_init_standalone_markdown_colors` | `_init_standalone_markdown_colors()` | L193 | 0 |

## [`src/markdown_stream.pl`](../src/markdown_stream.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `create_markdown_stream` | `create_markdown_stream()` | L3 | 2 |
| `_markdown_stream_emit_lines` | `_markdown_stream_emit_lines()` | L17 | 4 |
| `_markdown_stream_flush_table` | `_markdown_stream_flush_table()` | L25 | 4 |
| `_markdown_stream_process_line` | `_markdown_stream_process_line()` | L33 | 4 |
| `_markdown_stream_normalize_chunk` | `_markdown_stream_normalize_chunk()` | L57 | 2 |
| `markdown_stream_push` | `markdown_stream_push()` | L71 | 2 |
| `markdown_stream_flush` | `markdown_stream_flush()` | L84 | 2 |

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
| `_mcp_extract_method` | `_mcp_extract_method()` | L30 | 2 |
| `_mcp_protocol_version` | `_mcp_protocol_version()` | L40 | 2 |
| `_mcp_prepare_headers` | `_mcp_prepare_headers()` | L50 | 2 |
| `_mcp_write_curl_config` | `_mcp_write_curl_config()` | L84 | 2 |
| `_mcp_extract_session_id` | `_mcp_extract_session_id()` | L108 | 2 |
| `_mcp_format_result` | `_mcp_format_result()` | L127 | 2 |
| `mcp_http_post` | `mcp_http_post()` | L198 | 2 |
| `_mcp_is_stdio_server` | `_mcp_is_stdio_server()` | L352 | 10 |
| `mcp_transport_send` | `mcp_transport_send()` | L364 | 14 |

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
| `_task_completion_rules` | `_task_completion_rules()` | L25 | 0 |
| `_tool_boundaries_rules` | `_tool_boundaries_rules()` | L90 | 0 |
| `_security_rules` | `_security_rules()` | L122 | 0 |
| `_main_intro` | `_main_intro()` | L143 | 4 |
| `_plan_intro` | `_plan_intro()` | L160 | 4 |
| `_build_intro` | `_build_intro()` | L173 | 4 |
| `_compose_prompt_rules` | `_compose_prompt_rules()` | L187 | 4 |
| `get_subagent_base_prompt` | `get_subagent_base_prompt()` | L208 | 0 |
| `_resolve_prompt_system_info` | `_resolve_prompt_system_info()` | L214 | 2 |
| `_resolve_prompt_os_cpu` | `_resolve_prompt_os_cpu()` | L226 | 4 |
| `_resolve_prompt_env_rules` | `_resolve_prompt_env_rules()` | L238 | 4 |
| `_append_project_context` | `_append_project_context()` | L246 | 4 |
| `build_system_prompt` | `build_system_prompt()` | L259 | 2 |
| `build_subagent_prompt` | `build_subagent_prompt()` | L267 | 2 |
| `get_subagent_system_prompt` | `get_subagent_system_prompt()` | L279 | 2 |
| `get_subagent_initial_prompt` | `get_subagent_initial_prompt()` | L287 | 2 |
| `get_subagent_countdown_note` | `get_subagent_countdown_note()` | L293 | 4 |
| `get_subagent_graceful_exit_warning` | `get_subagent_graceful_exit_warning()` | L298 | 2 |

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
| `get_effective_system_prompt` | `get_effective_system_prompt()` | L246 | 8 |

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
| `build_headers` | `build_headers()` | L7 | 8 |
| `build_request` | `build_request()` | L21 | 8 |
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
| `_merge_consecutive_blocks` | `_merge_consecutive_blocks()` | L1 | 4 |
| `parse_response` | `parse_response()` | L22 | 6 |
| `_decode_openai_tool_args` | `_decode_openai_tool_args()` | L37 | 6 |
| `parse_response_openai` | `parse_response_openai()` | L53 | 2 |
| `parse_response_anthropic` | `parse_response_anthropic()` | L84 | 2 |
| `_extract_thought_signature` | `_extract_thought_signature()` | L94 | 4 |
| `_append_gemini_text_block` | `_append_gemini_text_block()` | L104 | 4 |
| `parse_response_gemini` | `parse_response_gemini()` | L117 | 2 |
| `has_thinking_block` | `has_thinking_block()` | L155 | 6 |
| `is_response_truncated` | `is_response_truncated()` | L164 | 2 |
| `extract_api_usage_anthropic` | `extract_api_usage_anthropic()` | L189 | 2 |
| `extract_api_usage_gemini` | `extract_api_usage_gemini()` | L201 | 2 |
| `extract_api_usage_openai` | `extract_api_usage_openai()` | L219 | 2 |
| `extract_api_usage` | `extract_api_usage()` | L236 | 2 |

## [`src/providers_stream.pl`](../src/providers_stream.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_stream_str` | `_stream_str()` | L3 | 20 |
| `get_stream_api_url` | `get_stream_api_url()` | L8 | 2 |
| `build_stream_request` | `build_stream_request()` | L21 | 2 |
| `create_stream_parser` | `create_stream_parser()` | L33 | 2 |
| `_emit_stream_callback` | `_emit_stream_callback()` | L58 | 8 |
| `_merge_hash_defined` | `_merge_hash_defined()` | L64 | 4 |
| `_anthropic_init_block` | `_anthropic_init_block()` | L72 | 2 |
| `_anthropic_start_block` | `_anthropic_start_block()` | L100 | 2 |
| `_anthropic_apply_delta` | `_anthropic_apply_delta()` | L133 | 2 |
| `_anthropic_message_delta` | `_anthropic_message_delta()` | L145 | 2 |
| `_feed_stream_anthropic` | `_feed_stream_anthropic()` | L154 | 2 |
| `_finalize_stream_anthropic` | `_finalize_stream_anthropic()` | L173 | 0 |
| `_gemini_apply_part` | `_gemini_apply_part()` | L200 | 2 |
| `_feed_stream_gemini` | `_feed_stream_gemini()` | L225 | 2 |
| `_finalize_stream_gemini` | `_finalize_stream_gemini()` | L244 | 0 |
| `_openai_apply_single_tool_call` | `_openai_apply_single_tool_call()` | L254 | 2 |
| `_openai_apply_delta` | `_openai_apply_delta()` | L272 | 2 |
| `_feed_stream_openai` | `_feed_stream_openai()` | L291 | 2 |
| `_finalize_stream_openai` | `_finalize_stream_openai()` | L308 | 0 |
| `feed_stream_event` | `feed_stream_event()` | L346 | 2 |
| `finalize_stream_parser` | `finalize_stream_parser()` | L362 | 2 |
| `_finish_thinking_line` | `_finish_thinking_line()` | L369 | 4 |
| `_stream_elapsed_secs` | `_stream_elapsed_secs()` | L375 | 2 |
| `_run_buffered_turn` | `_run_buffered_turn()` | L381 | 2 |
| `_run_streaming_turn` | `_run_streaming_turn()` | L392 | 2 |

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
| `record_session_api_usage` | `record_session_api_usage()` | L64 | 6 |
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
| `_session_scratch_base_dir` | `_session_scratch_base_dir()` | L288 | 2 |
| `get_session_scratch_dir` | `get_session_scratch_dir()` | L293 | 2 |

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
| `_utf8_prev_pos` | `_utf8_prev_pos()` | L8 | 4 |
| `_editor_headroom` | `_editor_headroom()` | L16 | 2 |
| `_editor_redraw` | `_editor_redraw()` | L38 | 14 |
| `_editor_finish_line` | `_editor_finish_line()` | L66 | 4 |
| `_editor_handle_resize` | `_editor_handle_resize()` | L74 | 2 |
| `_editor_read_raw_byte` | `_editor_read_raw_byte()` | L82 | 2 |
| `_editor_read_byte` | `_editor_read_byte()` | L101 | 10 |
| `_editor_read_csi` | `_editor_read_csi()` | L115 | 2 |
| `_editor_move_vertical` | `_editor_move_vertical()` | L133 | 2 |
| `_act_submit` | `_act_submit()` | L159 | 0 |
| `_act_ctrl_c` | `_act_ctrl_c()` | L165 | 0 |
| `_act_ctrl_d` | `_act_ctrl_d()` | L171 | 0 |
| `_act_newline` | `_act_newline()` | L178 | 0 |
| `_act_backspace` | `_act_backspace()` | L186 | 0 |
| `_act_delete` | `_act_delete()` | L196 | 0 |
| `_act_esc` | `_act_esc()` | L204 | 0 |
| `_editor_apply_action` | `_editor_apply_action()` | L232 | 6 |
| `_editor_move_horizontal` | `_editor_move_horizontal()` | L238 | 2 |
| `_editor_handle_csi` | `_editor_handle_csi()` | L249 | 2 |
| `_editor_handle_escape` | `_editor_handle_escape()` | L263 | 2 |
| `_editor_try_fast_append` | `_editor_try_fast_append()` | L273 | 2 |
| `_editor_insert_char` | `_editor_insert_char()` | L285 | 2 |
| `_editor_print_prompt` | `_editor_print_prompt()` | L303 | 2 |
| `_editor_init_state` | `_editor_init_state()` | L314 | 2 |
| `_editor_dispatch_byte` | `_editor_dispatch_byte()` | L332 | 2 |
| `_editor_run_loop` | `_editor_run_loop()` | L347 | 2 |
| `read_line_interactive` | `read_line_interactive()` | L365 | 10 |
| `read_secret_or_cancel` | `read_secret_or_cancel()` | L403 | 4 |
| `read_line_or_cancel` | `read_line_or_cancel()` | L410 | 2 |
| `_read_prompt_or_cancel` | `_read_prompt_or_cancel()` | L415 | 4 |

## [`src/terminal_geometry.pl`](../src/terminal_geometry.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_has_hires_time` | `_has_hires_time()` | L8 | 2 |
| `_hires_time` | `_hires_time()` | L9 | 4 |
| `_debug_log` | `_debug_log()` | L17 | 16 |
| `_utf8_char_len` | `_utf8_char_len()` | L40 | 8 |
| `_char_width` | `_char_width()` | L51 | 8 |
| `_display_width_chars` | `_display_width_chars()` | L64 | 4 |
| `_display_width` | `_display_width()` | L73 | 0 |
| `_consume_term_resized` | `_consume_term_resized()` | L86 | 4 |
| `_term_size` | `_term_size()` | L99 | 8 |
| `_is_cached_term_valid` | `_is_cached_term_valid()` | L121 | 2 |
| `_read_cpr_number` | `_read_cpr_number()` | L125 | 2 |
| `_query_cursor_pos` | `_query_cursor_pos()` | L149 | 4 |
| `_query_cursor_row` | `_query_cursor_row()` | L189 | 4 |
| `_probe_terminal_size` | `_probe_terminal_size()` | L205 | 2 |
| `_is_legacy_darwin` | `_is_legacy_darwin()` | L237 | 4 |
| `_should_probe_terminal_size` | `_should_probe_terminal_size()` | L249 | 2 |
| `_resolve_terminal_geometry` | `_resolve_terminal_geometry()` | L258 | 2 |
| `_advance_cell` | `_advance_cell()` | L288 | 4 |
| `_walk_cells` | `_walk_cells()` | L296 | 4 |
| `_walk_position` | `_walk_position()` | L304 | 6 |
| `_wrap_editor_text` | `_wrap_editor_text()` | L315 | 2 |
| `_cursor_positions` | `_cursor_positions()` | L342 | 2 |
| `_move_cursor_vertical` | `_move_cursor_vertical()` | L363 | 2 |
| `_decode_kitty_u` | `_decode_kitty_u()` | L396 | 2 |
| `_decode_csi_key` | `_decode_csi_key()` | L408 | 2 |
| `_can_use_extended_keys` | `_can_use_extended_keys()` | L420 | 4 |
| `_enable_extended_keys` | `_enable_extended_keys()` | L429 | 2 |
| `_disable_extended_keys` | `_disable_extended_keys()` | L436 | 2 |

## [`src/tool_params.pl`](../src/tool_params.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_first_nonempty_param` | `_first_nonempty_param()` | L2 | 14 |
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
| `confirm` | `confirm()` | L141 | 8 |
| `confirm_tool` | `confirm_tool()` | L150 | 14 |
| `get_subagent_tools` | `get_subagent_tools()` | L164 | 2 |
| `format_tool_result` | `format_tool_result()` | L193 | 6 |
| `_tool_invoke_subagent` | `_tool_invoke_subagent()` | L206 | 0 |
| `_tool_mcp_read_resource` | `_tool_mcp_read_resource()` | L214 | 0 |
| `run_tool` | `run_tool()` | L232 | 4 |
| `_dispatch_tool` | `_dispatch_tool()` | L248 | 2 |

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
| `_find_target_in_raw` | `_find_target_in_raw()` | L68 | 2 |
| `_replace_non_overlapping` | `_replace_non_overlapping()` | L80 | 2 |
| `_edit_file_by_target` | `_edit_file_by_target()` | L89 | 2 |
| `_expected_line_slice` | `_expected_line_slice()` | L116 | 2 |
| `_compute_relocated_range` | `_compute_relocated_range()` | L124 | 2 |
| `_relocate_target_lines` | `_relocate_target_lines()` | L134 | 2 |
| `_validate_edit_line_bounds` | `_validate_edit_line_bounds()` | L157 | 2 |
| `_apply_line_edit` | `_apply_line_edit()` | L166 | 2 |
| `_edit_file_by_range` | `_edit_file_by_range()` | L183 | 2 |
| `_read_utf8_lines` | `_read_utf8_lines()` | L203 | 2 |
| `_first_defined_param` | `_first_defined_param()` | L211 | 2 |
| `_validate_target_edit_params` | `_validate_target_edit_params()` | L219 | 2 |
| `_tool_edit_file` | `_tool_edit_file()` | L227 | 0 |
| `_tool_list_dir` | `_tool_list_dir()` | L260 | 0 |
| `_grep_scan_file` | `_grep_scan_file()` | L278 | 2 |
| `_tool_grep` | `_tool_grep()` | L304 | 0 |
| `_tool_glob` | `_tool_glob()` | L384 | 0 |

## [`src/transport.pl`](../src/transport.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_is_tty_active` | `_is_tty_active()` | L3 | 22 |
| `_has_request_body` | `_has_request_body()` | L8 | 6 |
| `_read_and_unlink` | `_read_and_unlink()` | L14 | 8 |
| `_create_secure_tempfile` | `_create_secure_tempfile()` | L30 | 10 |
| `_write_curl_config` | `_write_curl_config()` | L48 | 2 |
| `_build_curl_cmd` | `_build_curl_cmd()` | L77 | 8 |
| `_run_curl_sync` | `_run_curl_sync()` | L82 | 2 |
| `_exec_curl_child` | `_exec_curl_child()` | L89 | 2 |
| `_wait_curl_timer` | `_wait_curl_timer()` | L101 | 2 |
| `_execute_curl` | `_execute_curl()` | L123 | 2 |
| `_decode_api_response` | `_decode_api_response()` | L155 | 2 |
| `_is_retryable_error` | `_is_retryable_error()` | L176 | 4 |
| `_call_api_once` | `_call_api_once()` | L187 | 2 |
| `call_api` | `call_api()` | L235 | 12 |
| `quote` | `quote()` | L268 | 6 |

## [`src/transport_stream.pl`](../src/transport_stream.pl)

### Functions & Methods
| Symbol | Signature | Line | Callers |
| :--- | :--- | :--- | :--- |
| `_stream_nonempty` | `_stream_nonempty()` | L3 | 6 |
| `_write_stream_curl_config` | `_write_stream_curl_config()` | L8 | 2 |
| `_exec_stream_curl_child` | `_exec_stream_curl_child()` | L32 | 2 |
| `_terminate_stream_child` | `_terminate_stream_child()` | L46 | 2 |
| `_create_stream_state` | `_create_stream_state()` | L59 | 2 |
| `_is_stream_output_started` | `_is_stream_output_started()` | L79 | 4 |
| `_sse_dispatch_event` | `_sse_dispatch_event()` | L87 | 4 |
| `_sse_process_line` | `_sse_process_line()` | L106 | 4 |
| `_stream_consume_sse_bytes` | `_stream_consume_sse_bytes()` | L122 | 4 |
| `_parse_http_status_line` | `_parse_http_status_line()` | L134 | 4 |
| `_is_intermediate_http_status` | `_is_intermediate_http_status()` | L146 | 2 |
| `_stream_parse_headers` | `_stream_parse_headers()` | L152 | 2 |
| `_stream_feed_bytes` | `_stream_feed_bytes()` | L174 | 4 |
| `_stream_check_http_error` | `_stream_check_http_error()` | L187 | 2 |
| `_stream_check_child_exit` | `_stream_check_child_exit()` | L204 | 2 |
| `_stream_finish` | `_stream_finish()` | L216 | 2 |
| `_maybe_update_stream_timer` | `_maybe_update_stream_timer()` | L229 | 2 |
| `_normalize_stream_opts` | `_normalize_stream_opts()` | L241 | 2 |
| `_read_pipe_chunk` | `_read_pipe_chunk()` | L260 | 2 |
| `_normalize_wait_status` | `_normalize_wait_status()` | L271 | 2 |
| `_read_stream_pipe` | `_read_stream_pipe()` | L278 | 2 |
| `_run_stream_curl` | `_run_stream_curl()` | L299 | 2 |
| `_cleanup_stream_resources` | `_cleanup_stream_resources()` | L331 | 2 |
| `_record_stream_elapsed` | `_record_stream_elapsed()` | L342 | 2 |
| `_call_api_stream_once` | `_call_api_stream_once()` | L349 | 2 |
| `_stream_retry_wait` | `_stream_retry_wait()` | L378 | 2 |
| `call_api_stream` | `call_api_stream()` | L392 | 2 |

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
| `_summary_run_shell` | `_summary_run_shell()` | L77 | 0 |
| `_summary_list_dir` | `_summary_list_dir()` | L83 | 0 |
| `_summary_pattern_and_path` | `_summary_pattern_and_path()` | L89 | 4 |
| `_summary_grep` | `_summary_grep()` | L99 | 0 |
| `_summary_glob` | `_summary_glob()` | L100 | 0 |
| `_format_subagent_tag` | `_format_subagent_tag()` | L102 | 4 |
| `_summary_invoke_subagent` | `_summary_invoke_subagent()` | L107 | 0 |
| `_summary_fetch_url` | `_summary_fetch_url()` | L117 | 0 |
| `_summary_generic_tool` | `_summary_generic_tool()` | L123 | 0 |
| `format_tool_summary` | `format_tool_summary()` | L147 | 4 |
| `format_tool_call` | `format_tool_call()` | L157 | 2 |
| `tool_call_gap` | `tool_call_gap()` | L167 | 2 |
| `_format_dim_status` | `_format_dim_status()` | L172 | 6 |
| `format_thinking_status` | `format_thinking_status()` | L181 | 6 |
| `format_running_status` | `format_running_status()` | L187 | 2 |
| `finalize_thinking_line` | `finalize_thinking_line()` | L193 | 2 |
| `clear_thinking_line` | `clear_thinking_line()` | L198 | 12 |
| `_can_show_startup_status` | `_can_show_startup_status()` | L205 | 6 |
| `_format_startup_status_line` | `_format_startup_status_line()` | L213 | 4 |
| `startup_status_step` | `startup_status_step()` | L220 | 4 |
| `startup_status_update_last` | `startup_status_update_last()` | L229 | 2 |
| `startup_status_clear` | `startup_status_clear()` | L238 | 2 |
| `format_retry_status` | `format_retry_status()` | L250 | 4 |
| `_format_dim_line` | `_format_dim_line()` | L255 | 4 |
| `format_doom_loop_warning` | `format_doom_loop_warning()` | L264 | 4 |
| `format_doom_loop_stop` | `format_doom_loop_stop()` | L274 | 4 |
| `format_subagent_start` | `format_subagent_start()` | L283 | 2 |
| `format_subagent_tool_call` | `format_subagent_tool_call()` | L293 | 2 |
| `format_subagent_finish` | `format_subagent_finish()` | L302 | 4 |
| `show_banner` | `show_banner()` | L311 | 2 |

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
