package test

import (
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/gruntwork-io/terratest/modules/terraform"
)

const flociEndpoint = "https://localhost:4577"

// Never follow a redirect or use a proxy for verification requests.
func flociGet(path string, want int, result any) error {
	client := http.Client{Timeout: 10 * time.Second, Transport: &http.Transport{DisableKeepAlives: true}, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	resp, err := client.Get(flociEndpoint + path)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != want {
		return fmt.Errorf("GET %s: got HTTP %d, want %d", path, resp.StatusCode, want)
	}
	if result != nil {
		return json.NewDecoder(resp.Body).Decode(result)
	}
	return nil
}

func TestFlociStorageLifecycle(t *testing.T) {
	if os.Getenv("FLOCI_TEST") != "true" || os.Getenv("TERRATEST_OFFLINE") == "true" {
		t.Skip("set FLOCI_TEST=true for local integration")
	}
	var meta struct {
		Name, ResourceManager string
		Authentication        struct{ LoginEndpoint string }
	}
	if err := flociGet("/metadata/endpoints?api-version=2022-09-01", 200, &meta); err != nil {
		t.Fatal(err)
	}
	if meta.Name != "floci-az" || strings.TrimSuffix(meta.ResourceManager, "/") != flociEndpoint || strings.TrimSuffix(meta.Authentication.LoginEndpoint, "/") != flociEndpoint {
		t.Fatal("Refusing non-Floci endpoints")
	}

	// Neither the caller's Terraform state nor their Azure credentials are used.
	root := t.TempDir()
	dir := filepath.Join(root, "fixture")
	copyFiles(t, dir, "fixtures/floci/main.tf")
	files, err := filepath.Glob("../*.tf")
	if err != nil {
		t.Fatal(err)
	}
	copyFiles(t, filepath.Join(root, "under-test"), files...)
	for _, pair := range os.Environ() {
		key, _, _ := strings.Cut(pair, "=")
		if strings.HasPrefix(key, "ARM_") || strings.HasPrefix(key, "AZURE_") || strings.HasPrefix(key, "TF_CLI_ARGS") || strings.HasPrefix(key, "TF_VAR_") || key == "TF_REATTACH_PROVIDERS" || key == "TF_DATA_DIR" || key == "TF_WORKSPACE" {
			t.Setenv(key, "")
		}
	}
	workload := fmt.Sprintf("lc%x", time.Now().UnixNano())
	rg := "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-" + workload
	id := rg + "/providers/Microsoft.Storage/storageAccounts/st" + workload + "test"
	groupURL := rg + "?api-version=2022-09-01"
	accountURL := id + "?api-version=2023-05-01"
	for _, path := range []string{groupURL, accountURL} {
		if err := flociGet(path, 404, nil); err != nil {
			t.Fatal(err)
		}
	}
	opts := &terraform.Options{TerraformDir: dir, Vars: map[string]any{"workload": workload, "updated": false}, EnvVars: map[string]string{"CHECKPOINT_DISABLE": "1", "TF_IN_AUTOMATION": "true"}, NoColor: true}
	terraform.Init(t, opts)
	for _, key := range []string{"HTTPS_PROXY", "HTTP_PROXY", "https_proxy", "http_proxy"} {
		opts.EnvVars[key] = "http://127.0.0.1:1"
	}
	opts.EnvVars["NO_PROXY"] = "localhost,127.0.0.1"
	opts.EnvVars["no_proxy"] = opts.EnvVars["NO_PROXY"]
	defer func() {
		if _, err := terraform.DestroyE(t, opts); err != nil {
			t.Errorf("destroy: %v", err)
		}
		for _, path := range []string{accountURL, groupURL} {
			if err := flociGet(path, 404, nil); err != nil {
				t.Error(err)
			}
		}
	}()
	for _, phase := range []string{"created", "updated"} {
		if phase == "updated" {
			opts.Vars["updated"] = true
			plan := terraform.Plan(t, opts)
			if !strings.Contains(plan, "0 to add, 1 to change, 0 to destroy") {
				t.Fatal("expected an in-place storage account update")
			}
		}
		terraform.Apply(t, opts)
		if !strings.EqualFold(terraform.Output(t, opts, "storage_id"), id) {
			t.Fatal("unexpected storage ID")
		}
		var account struct {
			ID   string
			Tags map[string]string
		}
		if err := flociGet(accountURL, 200, &account); err != nil {
			t.Fatal(err)
		}
		if !strings.EqualFold(account.ID, id) || account.Tags["Phase"] != phase {
			t.Fatalf("Floci did not preserve the expected ID and %s tag", phase)
		}
		if terraform.PlanExitCode(t, opts) != 0 {
			t.Fatalf("expected no drift after %s", phase)
		}
	}
}
