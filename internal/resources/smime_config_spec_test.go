package resources

import "testing"

// TestSmimeConfigSpec checks the S/MIME settings of Outlook on the web: a
// tenant-wide setting without identity (Get-/Set-SmimeConfig take none here),
// with the parameters of Set-SmimeConfig except the CA certificate store
// (certificate data) and the one reserved for internal Microsoft use.
func TestSmimeConfigSpec(t *testing.T) {
	spec, ok := findSpec("smime_config")
	if !ok {
		t.Fatal("no spec for smime_config")
	}
	if !spec.singleton || spec.noun != "SmimeConfig" {
		t.Error("smime_config is the tenant-wide SmimeConfig setting")
	}
	if spec.identity != "" {
		t.Errorf("Get-SmimeConfig has no -Identity, got %q", spec.identity)
	}
	want := map[string]string{
		"owa_allow_user_choice_of_signing_certificate":           "OWAAllowUserChoiceOfSigningCertificate",
		"owa_always_encrypt":                                     "OWAAlwaysEncrypt",
		"owa_always_sign":                                        "OWAAlwaysSign",
		"owa_bcc_encrypted_email_forking":                        "OWABCCEncryptedEmailForking",
		"owa_check_crl_on_send":                                  "OWACheckCRLOnSend",
		"owa_clear_sign":                                         "OWAClearSign",
		"owa_crl_connection_timeout":                             "OWACRLConnectionTimeout",
		"owa_crl_retrieval_timeout":                              "OWACRLRetrievalTimeout",
		"owa_disable_crl_check":                                  "OWADisableCRLCheck",
		"owa_dl_expansion_timeout":                               "OWADLExpansionTimeout",
		"owa_encryption_algorithms":                              "OWAEncryptionAlgorithms",
		"owa_encrypt_temporary_buffers":                          "OWAEncryptTemporaryBuffers",
		"owa_force_smime_client_upgrade":                         "OWAForceSMIMEClientUpgrade",
		"owa_include_certificate_chain_and_root_certificate":     "OWAIncludeCertificateChainAndRootCertificate",
		"owa_include_certificate_chain_without_root_certificate": "OWAIncludeCertificateChainWithoutRootCertificate",
		"owa_include_smime_capabilities_in_message":              "OWAIncludeSMIMECapabilitiesInMessage",
		"owa_only_use_smart_card":                                "OWAOnlyUseSmartCard",
		"owa_sender_certificate_attributes_to_display":           "OWASenderCertificateAttributesToDisplay",
		"owa_signed_email_certificate_inclusion":                 "OWASignedEmailCertificateInclusion",
		"owa_signing_algorithms":                                 "OWASigningAlgorithms",
		"owa_triple_wrap_signed_encrypted_mail":                  "OWATripleWrapSignedEncryptedMail",
		"owa_use_key_identifier":                                 "OWAUseKeyIdentifier",
		"owa_use_secondary_proxies_when_finding_certificates":    "OWAUseSecondaryProxiesWhenFindingCertificates",
		"no_sign_on_reply":                                       "NoSignOnReply",
	}
	have := map[string]field{}
	for _, f := range spec.fields {
		have[f.name] = f
	}
	for name, param := range want {
		f, ok := have[name]
		if !ok {
			t.Errorf("missing attribute %s", name)
			continue
		}
		if f.param != param {
			t.Errorf("%s maps to %s, want %s", name, f.param, param)
		}
	}
	if len(spec.fields) != len(want) {
		t.Errorf("%d attributes, want %d", len(spec.fields), len(want))
	}
	for _, excluded := range []string{"SMIMECertificateIssuingCA", "OWACopyRecipientHeaders"} {
		for _, f := range spec.fields {
			if f.param == excluded {
				t.Errorf("%s stays out: certificate data or reserved for internal use", excluded)
			}
		}
	}
}
