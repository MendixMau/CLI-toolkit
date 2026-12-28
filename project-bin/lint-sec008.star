# lint-sec008.star: read by mxcli, started by `bin/mendix-gate.sh lint` (extra rules).
# Source: sec_unconstrained_pii_read.star of mxcli (mendixlabs/mxcli, Apache License 2.0).
# Changed here, 2026-12-28: the name test. ssn and bsn count only as a word of their own (SSN, CustomerSsn, ssn_nr),
# not inside BusinessName, ProcessName or WebsNr, and a yes/no attribute about the data (IsEmailConfirmed, EmailVerified,
# or any Boolean) is not the data. An all-lowercase joined name (customerssn) is not seen. The rest is mxcli's text.
#
# SEC008: Unconstrained READ on Entities Containing PII Attributes
#
# Flags entities that contain personally identifiable information (PII) where
# at least one module role has READ access with no XPath constraint.
# An unconstrained READ means a role can retrieve ALL rows — typically
# inappropriate for PII entities where access should be scoped to the
# current user's own data.

RULE_ID = "SEC008"
RULE_NAME = "UnconstrainedPiiRead"
DESCRIPTION = "Roles can read all rows of entities containing PII without XPath row-scoping"
CATEGORY = "security"
SEVERITY = "warning"

PII_PATTERNS = [
    "email",
    "password",
    "creditcard",
    "credit_card",
    "cardnumber",
    "dateofbirth",
    "date_of_birth",
    "birthdate",
    "socialsecurity",
    "passport",
    "phonenumber",
    "phone_number",
    "iban",
    "taxid",
    "tax_id",
    "nationalid",
    "driverlicense",
]

# Short patterns, as a whole word: ssn, ssn_nr | Ssn, CustomerSsn | SSN, SSNNumber, BSNnummer.
PII_WORDS = "(^|[^A-Za-z])(ssn|bsn)([^a-z]|$)|(Ssn|Bsn)([^a-z]|$)|(^|[^A-Z])(SSN|BSN)([^A-Z]|[A-Z][a-z]|$)"

# Names that say something about the data and do not hold it.
YES_NO = "^(Is|Has|Can|Should|Allow|Use|Send)[A-Z]|^(is|has)_|[a-z](Confirmed|Verified|Validated|Sent|Required|Enabled)$|(_|email)(confirmed|verified|validated|sent|required|enabled)$"

def is_pii(name, data_type):
    if data_type.lower() == "boolean" or matches(name, YES_NO):
        return False
    if matches(name, PII_WORDS):
        return True
    for pattern in PII_PATTERNS:
        if pattern in name.lower():
            return True
    return False

def check():
    violations = []
    for e in entities():
        if e.entity_type != "Persistent" or e.is_external:
            continue

        # Check for PII-sounding attributes
        pii_attrs = []
        for attr in attributes_for(e.qualified_name):
            if is_pii(attr.name, getattr(attr, "data_type", "") or ""):
                pii_attrs.append(attr.name)

        if len(pii_attrs) == 0:
            continue

        # Find roles with unconstrained READ
        unconstrained_roles = []
        for perm in permissions_for(e.qualified_name):
            if perm.access_type == "READ" and perm.member_name == "" and not perm.is_constrained:
                unconstrained_roles.append(perm.module_role_name)

        if len(unconstrained_roles) > 0:
            violations.append(violation(
                message="Entity '{}' contains PII attributes ({}) and is readable without XPath row constraints by: {}".format(
                    e.qualified_name,
                    ", ".join(pii_attrs),
                    ", ".join(unconstrained_roles),
                ),
                location=location(
                    module=e.module_name,
                    document_type="Entity",
                    document_name=e.qualified_name,
                ),
                suggestion="Add XPath constraints to scope access to the current user's own data, e.g. [Sales.Order_Customer/Sales.Customer/id = '[%CurrentUser%]']",
            ))

    return violations
