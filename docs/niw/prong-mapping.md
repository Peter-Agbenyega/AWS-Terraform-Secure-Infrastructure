# Dhanasar Prong Mapping

## Matter of Dhanasar (2016) — Evidence Matrix

This document maps each of the three prongs established by *Matter of Dhanasar*, 26 I&N Dec. 884 (AAO 2016), to specific categories of evidence and to the locations of that evidence within this repository or Peter Christian Agbenyega's professional record. It is designed for counsel's use when drafting the cover letter, attorney brief, or exhibit list for the Form I-140 NIW petition.

---

## Prong 1: The Proposed Endeavor Has Substantial Merit and National Importance

*Dhanasar* Prong 1 asks whether the petitioner's proposed endeavor is not merely personally beneficial but carries significance beyond the petitioner's immediate employer or client base. USCIS has found national importance where the endeavor is responsive to a documented national need, aligns with federal policy priorities, or has the potential for broad impact across sectors or geographic regions.

| Dhanasar Prong | Evidence Category | Specific Evidence | Repository Location |
|---|---|---|---|
| **Prong 1** — Substantial Merit | Core narrative statement | National Importance Statement: argues that the landing zone directly addresses the documented U.S. SMB cybersecurity gap with a reusable, open-source, compliance-mapped engineering artifact | `docs/niw/national-importance-statement.md` |
| **Prong 1** — Substantial Merit | Federal policy alignment | Alignment with Executive Order 14028 (May 2021): the landing zone implements cloud security standards (Zero Trust principles, centralized logging, supply chain risk controls) that EO 14028 directs federal agencies and contractors to adopt | `docs/niw/smb-cybersecurity-case.md` §I; `docs/niw/citations-and-references.md` §1.1 |
| **Prong 1** — Substantial Merit | Federal policy alignment | Alignment with National Cybersecurity Strategy (March 2023): the project directly implements the Strategy's "secure by default" and "rebalancing" policy vision by providing compliance-embedded infrastructure that organizations can deploy without in-house security expertise | `docs/niw/national-importance-statement.md` §I; `docs/niw/smb-cybersecurity-case.md` §I |
| **Prong 1** — Substantial Merit | Standards implementation | NIST SP 800-53 Rev. 5 compliance mappings: control-by-control traceability between Terraform modules and SP 800-53 control families | `docs/compliance/` (compliance mapping matrices) |
| **Prong 1** — Substantial Merit | Standards implementation | CIS AWS Foundations Benchmark v3.0.0 compliance mappings: module-level traceability to CIS Benchmark controls, validated by CI/CD pipeline on every code change | `docs/compliance/`; `.github/workflows/` (CI/CD pipeline definitions) |
| **Prong 1** — Substantial Merit | Standards implementation | CISA Cross-Sector CPG alignment: landing zone controls satisfy or support multiple CPG categories (account security, data security, logging and detection) | `docs/compliance/`; `docs/niw/smb-cybersecurity-case.md` §II |
| **Prong 1** — National Importance | SMB sector evidence | Extended evidentiary argument on U.S. SMB cybersecurity gap, grounded in EO 14028, National Cybersecurity Strategy, National Cyber Workforce and Education Strategy, CISA CPGs, NIST CSF 2.0, Verizon DBIR, and SBA Office of Advocacy data | `docs/niw/smb-cybersecurity-case.md` |
| **Prong 1** — National Importance | Economic scale evidence | SBA Office of Advocacy data establishing that SMBs constitute the vast majority of U.S. employer firms and employ close to half of the private-sector workforce — establishing the foundational scale of the sector the project serves | `docs/niw/smb-cybersecurity-case.md` §III; `docs/niw/citations-and-references.md` §5.1 |
| **Prong 1** — National Importance | Supply chain security nexus | Analysis of SMB role in federal contractor supply chains and critical infrastructure, establishing that SMB cybersecurity posture has direct national security implications | `docs/niw/smb-cybersecurity-case.md` §III |
| **Prong 1** — National Importance | Open-source public benefit | Apache 2.0 license: makes the landing zone freely available to all U.S. organizations regardless of size or revenue, converting a single engineering investment into a national-scale public good | Repository root `LICENSE` file |

---

## Prong 2: The Petitioner Is Well Positioned to Advance the Proposed Endeavor

*Dhanasar* Prong 2 asks whether the petitioner has the skills, knowledge, credentials, and track record to make meaningful progress on the proposed endeavor. USCIS considers education, professional experience, certifications, prior accomplishments, and evidence that the petitioner is already advancing the endeavor rather than merely proposing to do so.

| Dhanasar Prong | Evidence Category | Specific Evidence | Repository Location / External Source |
|---|---|---|---|
| **Prong 2** — Technical Skill | Engineering artifacts | Production-quality Terraform modules implementing NIST SP 800-53 and CIS AWS Foundations Benchmark controls: demonstrates advanced IaC and cloud security engineering skill | Repository root; `modules/` directory |
| **Prong 2** — Technical Skill | CI/CD security pipeline | Integrated `tfsec`, `checkov`, and `terrascan` static analysis in CI/CD pipeline: demonstrates automated compliance validation methodology and DevSecOps engineering practice | `.github/workflows/` |
| **Prong 2** — Technical Skill | Architecture decision records | ADRs documenting the security rationale behind architectural choices: demonstrates expert-level security engineering judgment and professional documentation practice | `docs/adr/` |
| **Prong 2** — Professional Credentials | AWS certifications | AWS Certified Solutions Architect – Associate (SAA-C03): validates foundational AWS architecture knowledge | Peter's professional record / AWS credential verification |
| **Prong 2** — Professional Credentials | AWS certifications | AWS Certified Solutions Architect – Professional (SAP-C02): validates advanced AWS architecture design and optimization competency at the highest architect tier | Peter's professional record / AWS credential verification |
| **Prong 2** — Professional Credentials | AWS certifications | AWS Certified Security – Specialty (SCS-C02): validates specialized AWS security engineering competency, directly relevant to the security-hardened landing zone | Peter's professional record / AWS credential verification |
| **Prong 2** — Academic Credentials | Graduate education | Master of Science in Cloud Computing, University of Maryland Global Campus (UMGC): provides formal academic grounding in cloud architecture, security, and distributed systems theory | Peter's academic transcripts / UMGC degree documentation |
| **Prong 2** — Track Record | Client engagement evidence | Demonstrated delivery of cloud security improvements for Adcar Technology LLC and other clients: establishes real-world application of the skills and methodologies embedded in the landing zone | Client testimonial letters (see `docs/niw/client-testimonial-template.md`); engagement documentation |
| **Prong 2** — Track Record | Repository activity | Commit history, issue resolution, and documentation improvements in this repository: demonstrates ongoing, active development and maintenance of the proposed endeavor | Repository commit history (`git log`) |
| **Prong 2** — Track Record | Compliance documentation | Compliance mapping matrices and ADRs demonstrating systematic security engineering practice across the repository's full scope | `docs/compliance/`; `docs/adr/` |

---

## Prong 3: On Balance, It Would Be Beneficial to the United States to Waive the Job Offer and Labor Certification Requirements

*Dhanasar* Prong 3 asks whether requiring the petitioner to obtain a traditional labor certification and employer-sponsored job offer would, on balance, be contrary to the national interest. USCIS considers whether the endeavor is inherently self-directed (i.e., not tied to a single employer's benefit), whether the petitioner's contributions extend broadly to the public, and whether there is an urgency or uniqueness to the petitioner's work that makes the waiver appropriate.

| Dhanasar Prong | Evidence Category | Specific Evidence | Repository Location / External Source |
|---|---|---|---|
| **Prong 3** — Broad Public Benefit | Open-source license | Apache 2.0 license: ensures the landing zone's security benefits accrue to all U.S. organizations, not merely to the petitioner's employer. The project is a public good, not a proprietary asset. | Repository root `LICENSE` file |
| **Prong 3** — Broad Public Benefit | Reusable module design | Modular Terraform architecture designed for deployment by any organization with an AWS account: demonstrates that the project's benefit is inherently distributed rather than employer-specific | `modules/` directory; repository `README.md` |
| **Prong 3** — Broad Public Benefit | Compliance documentation | NIST SP 800-53 and CIS Benchmark mapping documentation released publicly alongside the code: enables any deploying organization to produce audit-ready compliance documentation, not just organizations Peter directly advises | `docs/compliance/` |
| **Prong 3** — National Need | SMB cybersecurity gap | Extended evidentiary case establishing that the SMB cybersecurity gap is a documented, chronic, nationally significant problem that existing market solutions have not adequately addressed | `docs/niw/smb-cybersecurity-case.md` |
| **Prong 3** — National Need | Federal policy urgency | EO 14028, the National Cybersecurity Strategy, and the National Cyber Workforce and Education Strategy collectively establish that the U.S. government has identified this gap as a national priority requiring urgent action — supporting the argument that there is a national interest in not delaying Peter's continued contribution | `docs/niw/citations-and-references.md` §1–2 |
| **Prong 3** — Independence from Employer | Self-directed nature | The landing zone is a public GitHub repository maintained by Peter independently of any single employer engagement. Its value to the nation does not depend on Peter maintaining a particular employment relationship. | Repository public URL; `LICENSE` file |
| **Prong 3** — Unique Contribution | Combined skill set | The combination of AWS Solutions Architect – Professional, AWS Security Specialty certification, M.S. in Cloud Computing, and demonstrated IaC compliance engineering practice represents a skill intersection that is relatively rare in the U.S. market — supporting the argument that the waiver serves the national interest by retaining this specific expertise | Peter's professional record; `docs/niw/prong-mapping.md` Prong 2 rows |
| **Prong 3** — Unique Contribution | Client impact evidence | Testimonial letters from clients documenting measurable improvements in security posture attributable specifically to Peter's work: demonstrates that the petitioner's expertise produces concrete, verifiable national security benefit | `docs/niw/client-testimonial-template.md`; completed testimonial letters from clients |

---

## Summary: Evidence Availability Status

| Evidence Item | Status | Action Required |
|---|---|---|
| National Importance Statement | Complete | In repository (`docs/niw/national-importance-statement.md`) |
| SMB Cybersecurity Case | Complete | In repository (`docs/niw/smb-cybersecurity-case.md`) |
| Citations and References | Complete | In repository (`docs/niw/citations-and-references.md`) |
| Compliance Mapping Matrices | Existing | Located in `docs/compliance/` — counsel should review and attach relevant pages |
| Architecture Decision Records | Existing | Located in `docs/adr/` — counsel should select ADRs most relevant to security rationale |
| CI/CD Pipeline Definitions | Existing | Located in `.github/workflows/` — attach as exhibit demonstrating automated compliance enforcement |
| Terraform Modules | Existing | Repository root and `modules/` — counsel may wish to provide annotated excerpts rather than full code |
| AWS Certifications (SAA-C03, SAP-C02, SCS-C02) | To Be Collected | Peter to provide certification verification letters or digital badges from AWS |
| UMGC M.S. Transcripts | To Be Collected | Peter to provide official transcripts from UMGC |
| Client Testimonial Letters | To Be Collected | Send `client-testimonial-template.md` to Adcar Technology LLC and other clients; collect completed, signed letters on company letterhead |

---

*Prepared in support of the Form I-140 NIW petition for Peter Christian Agbenyega.*
*Legal standard: Matter of Dhanasar, 26 I&N Dec. 884 (AAO 2016).*
