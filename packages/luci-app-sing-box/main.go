// The embedded UI uses the LuCI cookie path on a separate LAN port.
// Never pass browser headers (especially cookies) through to sing-box.
package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"syscall"
	"time"
)

const prefix = "/cgi-bin/luci/sing-box/"
const rpc = "daemon.StartedService/"
const base = "/usr/share/luci-app-sing-box/"

var sessionID = regexp.MustCompile("^[0-9a-f]{32}$")
var method = regexp.MustCompile("^[a-zA-Z]+$")
var slots = make(chan struct{}, 32)
var backend = &http.Client{Transport: &http.Transport{ResponseHeaderTimeout: 10 * time.Second}, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}

func session(sid string, check string) bool {
	if !sessionID.MatchString(sid) || sid == strings.Repeat("0", 32) {
		return false
	}
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "/usr/bin/ucode", base+"session.uc", check)
	cmd.Stdin = strings.NewReader(sid)
	return cmd.Run() == nil
}

func secret(path string) string {
	var cfg struct {
		Services []struct {
			Type, Listen, Secret string
			Port                 int `json:"listen_port"`
		}
	}
	b, err := os.ReadFile(path)
	if err != nil || json.Unmarshal(b, &cfg) != nil {
		return ""
	}
	for _, s := range cfg.Services {
		if s.Type == "api" && s.Listen == "127.0.0.1" && s.Port == 9090 {
			return s.Secret
		}
	}
	return ""
}

func serve(cfg string) http.HandlerFunc {
	static := http.StripPrefix(prefix, http.FileServer(http.Dir(base+"dashboard")))
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		w.Header().Set("X-Content-Type-Options", "nosniff")
		if !strings.HasPrefix(r.URL.Path, prefix) {
			http.NotFound(w, r)
			return
		}
		host, port, err := net.SplitHostPort(r.Host)
		if err != nil || port != "9091" || !validHost.MatchString(host) {
			http.Error(w, "Invalid host", 400)
			return
		}
		w.Header().Set("Content-Security-Policy", "frame-ancestors http://"+host+"; connect-src 'self'; worker-src 'none'; object-src 'none'; base-uri 'none'")
		path := strings.TrimPrefix(r.URL.Path, prefix)
		isAPI := strings.HasPrefix(path, rpc)
		if isAPI && (r.Method != "POST" || r.Header.Get("Origin") != "http://"+r.Host || !strings.HasPrefix(r.Header.Get("Content-Type"), "application/grpc-web") || !method.MatchString(strings.TrimPrefix(path, rpc))) {
			http.Error(w, "Forbidden", 403)
			return
		}
		cookie, err := r.Cookie("sysauth_http")
		if err != nil {
			http.Error(w, "Sign in to LuCI first", 403)
			return
		}
		select {
		case slots <- struct{}{}:
			defer func() { <-slots }()
		default:
			http.Error(w, "Busy", 503)
			return
		}
		if !session(cookie.Value, "request") {
			http.Error(w, "LuCI session expired or access denied", 403)
			return
		}
		if !isAPI {
			if r.Method != "GET" && r.Method != "HEAD" {
				http.Error(w, "Method not allowed", 405)
				return
			}
			static.ServeHTTP(w, r)
			return
		}
		key := secret(cfg)
		if key == "" {
			http.Error(w, "Local API is not configured", 503)
			return
		}
		ctx, cancel := context.WithCancel(r.Context())
		defer cancel()
		// Do not keep a subscribed client connected after logout.
		go func() {
			tick := time.NewTicker(10 * time.Second)
			defer tick.Stop()
			for {
				select {
				case <-ctx.Done():
					return
				case <-tick.C:
					if !session(cookie.Value, "stream") {
						cancel()
						return
					}
				}
			}
		}()
		req, err := http.NewRequestWithContext(ctx, "POST", "http://127.0.0.1:9090/"+path, http.MaxBytesReader(w, r.Body, 4<<20))
		if err != nil {
			http.Error(w, "Bad request", 400)
			return
		}
		req.Header.Set("Authorization", "Bearer "+key)
		for _, k := range []string{"Content-Type", "X-Grpc-Web", "Accept-Language", "Grpc-Timeout"} {
			req.Header.Set(k, r.Header.Get(k))
		}
		resp, err := backend.Do(req)
		if err != nil {
			http.Error(w, "sing-box unavailable", 502)
			return
		}
		defer resp.Body.Close()
		for _, k := range []string{"Content-Type", "Grpc-Status", "Grpc-Message", "Grpc-Status-Details-Bin"} {
			if v := resp.Header.Get(k); v != "" {
				w.Header().Set(k, v)
			}
		}
		w.WriteHeader(resp.StatusCode)
		ctrl := http.NewResponseController(w)
		ctrl.Flush()
		buf := make([]byte, 32<<10)
		for {
			n, err := resp.Body.Read(buf)
			if n > 0 {
				ctrl.SetWriteDeadline(time.Now().Add(15 * time.Second))
				if _, e := w.Write(buf[:n]); e != nil {
					return
				}
				if ctrl.Flush() != nil {
					return
				}
				ctrl.SetWriteDeadline(time.Time{})
			}
			if err != nil {
				return
			}
		}
	}
}

var validHost = regexp.MustCompile("^[A-Za-z0-9.-]+$")

func main() {
	if len(os.Args) != 3 || net.ParseIP(os.Args[1]).To4() == nil || !filepath.IsAbs(os.Args[2]) {
		log.Fatal("Expected LAN IPv4 and config path")
	}
	lc := net.ListenConfig{Control: func(_, _ string, c syscall.RawConn) error {
		var e error
		if err := c.Control(func(fd uintptr) {
			e = syscall.SetsockoptString(int(fd), syscall.SOL_SOCKET, syscall.SO_BINDTODEVICE, "br-lan")
		}); err != nil {
			return err
		}
		return e
	}}
	l, err := lc.Listen(context.Background(), "tcp4", fmt.Sprintf("%s:9091", os.Args[1]))
	if err != nil {
		log.Fatal(err)
	}
	srv := http.Server{Handler: serve(os.Args[2]), ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 20 * time.Second, IdleTimeout: 30 * time.Second, MaxHeaderBytes: 16384}
	log.Fatal(srv.Serve(l))
}
