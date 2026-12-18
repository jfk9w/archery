package main

import (
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestFailClosed(t *testing.T) {
	for _, path := range []string{prefix, prefix + rpc + "GetVersion"} {
		for _, cookie := range []string{"", "invalid", strings.Repeat("0", 32)} {
			r := httptest.NewRequest("POST", "http://router:9091"+path, nil)
			r.Header.Set("Content-Type", "application/grpc-web+proto")
			r.Header.Set("Origin", "http://router:9091")
			r.Header.Set("Cookie", "sysauth_http="+cookie)
			w := httptest.NewRecorder()
			serve("missing")(w, r)
			if w.Code != 403 {
				t.Fatalf("expected forbidden, got %d", w.Code)
			}
		}
	}
}

func TestOnlyLocalAPI(t *testing.T) {
	path := filepath.Join(t.TempDir(), "config.json")
	for _, host := range []string{"0.0.0.0", "192.168.1.1", "127.0.0.1"} {
		body := `{"services":[{"type":"api","listen":"` + host + `","listen_port":9090,"secret":"test"}]}`
		if err := os.WriteFile(path, []byte(body), 0600); err != nil {
			t.Fatal(err)
		}
		if (secret(path) == "test") != (host == "127.0.0.1") {
			t.Fatal(host)
		}
	}
}
