"""dlog 日志打印。格式：[日期时间][日志类型][平台][类名.函数名 Line:行]: 日志内容

Python 3.13。调用位置用 ``code.co_qualname``（3.11+）和当前帧行号，
跳过本模块内的封装，使 ``dlog.d`` / ``dlog.center`` 都指向外部调用点。
"""

from __future__ import annotations

import platform
import sys
from datetime import datetime


class dlog:
    """与 Dart ``DLog`` 对齐的分级日志。"""

    enable_log = True
    enable_color = False

    _ansi_reset = "\x1b[0m"
    _ansi_red = "\x1b[31m"
    _ansi_green = "\x1b[32m"
    _ansi_yellow = "\x1b[33m"
    _ansi_blue = "\x1b[34m"

    @staticmethod
    def d(message: object) -> str:
        """打印调试日志。"""
        return dlog._print_log("DEBUG", message, dlog._ansi_blue)

    @staticmethod
    def i(message: object) -> str:
        """打印信息日志。"""
        return dlog._print_log("INFO", message, dlog._ansi_green)

    @staticmethod
    def w(message: object) -> str:
        """打印警告日志。"""
        return dlog._print_log("WARN", message, dlog._ansi_yellow)

    @staticmethod
    def e(message: object) -> str:
        """打印错误日志。"""
        return dlog._print_log("ERROR", message, dlog._ansi_red)

    @staticmethod
    def center(lines: list[str]) -> None:
        """按最长一行居中后逐行以 DEBUG 输出。"""
        if not lines:
            return
        max_length = max(len(text) for text in lines)

        def line(text: str) -> str:
            fill_count = max_length - len(text)
            left = fill_count // 2
            return f"{' ' * left}{text}{' ' * (fill_count - left)}"

        for text in lines:
            dlog.d(line(text))

    @staticmethod
    def _caller_frame():
        here = dlog._print_log.__code__.co_filename
        frame = sys._getframe(1)
        while frame is not None:
            if frame.f_code.co_filename != here:
                return frame
            frame = frame.f_back
        return None

    @staticmethod
    def _caller_info() -> tuple[str, str, int]:
        frame = dlog._caller_frame()
        if frame is None:
            return ("Unknown", "unknown", 0)
        qualname = frame.f_code.co_qualname
        if ".<locals>." in qualname:
            owner, _, function_name = qualname.rpartition(".<locals>.")
            class_name = owner.split(".")[0] or "Unknown"
        else:
            parts = qualname.split(".")
            if len(parts) >= 2:
                class_name, function_name = parts[-2], parts[-1]
            else:
                class_name, function_name = "Unknown", parts[0] if parts else "unknown"
        return (class_name, function_name, frame.f_lineno)

    @staticmethod
    def _platform() -> str:
        name = platform.system().lower()
        if name == "darwin":
            return "macos"
        return name

    @staticmethod
    def _print_log(level: str, message: object, ansi_color: str) -> str:
        """输出一条日志，并返回实际打印的字符串。关闭日志或 ``python -O`` 时返回空串。"""
        if not dlog.enable_log or not __debug__:
            return ""

        class_name, function_name, line_number = dlog._caller_info()
        log_message = (
            f"[{datetime.now()}][{level}][{dlog._platform()}]"
            f"[{class_name}.{function_name} Line:{line_number}]: {message}"
        )
        if dlog.enable_color:
            log_message = f"{ansi_color}{log_message}{dlog._ansi_reset}"
        print(log_message)
        return log_message
