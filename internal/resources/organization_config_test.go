package resources

import (
	"context"
	"testing"

	"github.com/hashicorp/terraform-plugin-framework/resource"
	"github.com/hashicorp/terraform-plugin-framework/types"
)

// TestOrganizationConfigDefaultAuthenticationPolicy checks that the default
// authentication policy is an optional attribute, sent as
// DefaultAuthenticationPolicy only when set and read back from Exchange.
func TestOrganizationConfigDefaultAuthenticationPolicy(t *testing.T) {
	var resp resource.SchemaResponse
	(&organizationConfigResource{}).Schema(context.Background(), resource.SchemaRequest{}, &resp)
	a, ok := resp.Schema.Attributes["default_authentication_policy"]
	if !ok {
		t.Fatal("no default_authentication_policy attribute")
	}
	if !a.IsOptional() || !a.IsComputed() {
		t.Error("default_authentication_policy must be optional and computed (partial management)")
	}

	r := &organizationConfigResource{}
	p := r.buildSetParams(organizationConfigModel{
		DefaultAuthenticationPolicy: types.StringValue("Block basic auth"),
	})
	if p["DefaultAuthenticationPolicy"] != "Block basic auth" {
		t.Errorf("DefaultAuthenticationPolicy = %q, want the policy name", p["DefaultAuthenticationPolicy"])
	}
	p = r.buildSetParams(organizationConfigModel{DefaultAuthenticationPolicy: types.StringNull()})
	if _, sent := p["DefaultAuthenticationPolicy"]; sent {
		t.Error("an attribute left out of the configuration must not be sent")
	}

	m := organizationConfigFromAPI(organizationConfigAPIResponse{DefaultAuthenticationPolicy: "Block basic auth"})
	if m.DefaultAuthenticationPolicy.ValueString() != "Block basic auth" {
		t.Errorf("read back %q", m.DefaultAuthenticationPolicy.ValueString())
	}
}
