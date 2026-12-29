"""How gunicorn runs the API; it reads this file by itself"""

import os

bind = f"0.0.0.0:{os.environ.get('PORT', '5000')}"

workers = int(os.environ.get("WEB_WORKERS", "2"))

# Most of a request is waiting for the database so threads share a worker
threads = int(os.environ.get("WEB_THREADS", "4"))

timeout = 120

# Longer than the proxy keeps an idle connection
keepalive = 75

accesslog = "-"
