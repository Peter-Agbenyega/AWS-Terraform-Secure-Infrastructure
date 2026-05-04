# EB2 National Interest Waiver (NIW) Petition Support — Documentation Index

## Purpose

This folder contains supporting documentation for Peter Christian Agbenyega's Form I-140 Immigrant Petition for Alien Workers under the EB-2 classification with a National Interest Waiver (NIW). The legal standard governing this petition is **Matter of Dhanasar**, 26 I&N Dec. 884 (AAO 2016), which established the three-prong framework that USCIS applies when evaluating whether to waive the normal job offer and labor certification requirements in the national interest.

Under *Dhanasar*, USCIS considers whether:

1. The petitioner's proposed endeavor has **substantial merit and national importance**;
2. The petitioner is **well positioned to advance** the proposed endeavor; and
3. On balance, it would be **beneficial to the United States to waive** the job offer and labor certification requirements.

All documents in this folder are authored to address one or more of those prongs directly and should be read together as a unified evidentiary package.

---

## Document Inventory

| File | Purpose | Primary Dhanasar Prong(s) |
|---|---|---|
| `national-importance-statement.md` | Core narrative establishing that Peter's open-source, security-hardened AWS landing zone addresses a documented national cybersecurity gap affecting U.S. small and medium businesses (SMBs). Argues that the endeavor carries substantial merit and national importance. | Prong 1 |
| `smb-cybersecurity-case.md` | Extended evidentiary deep dive into the U.S. SMB cyber-risk landscape, grounding the national-importance argument in federal policy (EO 14028, National Cybersecurity Strategy, NIST CSF 2.0, CISA CPGs) and authoritative industry data. | Prong 1 (supporting) |
| `prong-mapping.md` | Structured table mapping each *Dhanasar* prong to specific, locatable evidence within this repository and Peter's professional record. Designed for counsel's use when drafting the cover letter or brief. | Prongs 1, 2, 3 |
| `citations-and-references.md` | Complete bibliography of every federal document, standard, strategy, and industry report cited across this documentation set. Entries are grouped by category and include stable URLs for USCIS adjudicator verification. | All prongs (evidentiary foundation) |
| `client-testimonial-template.md` | Fillable letter template for clients or employers (e.g., Adcar Technology LLC) to confirm on their letterhead the specific security improvements Peter delivered, the business impact, and his expert role. | Prong 2 and 3 |

---

## How This Repository Supports the Petition

The repository itself — `AWS-Terraform-Secure-Infrastructure` — is the proposed endeavor. It is a reusable Infrastructure-as-Code (IaC) platform written in Terraform that:

- Implements security controls mapped to **NIST SP 800-53 Rev. 5** and the **CIS AWS Foundations Benchmark v3.0.0**;
- Automates compliance validation through CI/CD pipelines integrating `tfsec`, `checkov`, and `terrascan`;
- Is licensed under **Apache 2.0**, making it freely available to U.S. small businesses, nonprofits, and government contractors who cannot afford enterprise compliance tooling;
- Is documented with Architecture Decision Records (ADRs) and compliance mapping matrices that lower the barrier for any organization to adopt security-by-default cloud infrastructure.

The combination of the public repository, its open license, its compliance rigor, and the national policy context documented in this folder constitutes Peter's evidentiary package for all three *Dhanasar* prongs.

---

## Instructions for Counsel

1. Read `national-importance-statement.md` first — it provides the overarching narrative frame.
2. Use `smb-cybersecurity-case.md` as the source for all factual citations about the SMB cyber-risk problem; do not paraphrase statistics beyond what those sources support.
3. Use `prong-mapping.md` to locate specific artifacts in the repository for each prong.
4. Attach `citations-and-references.md` as a separate exhibit or incorporate it into the brief's footnotes.
5. Send `client-testimonial-template.md` to Adcar Technology LLC (or other clients) with instructions to print on company letterhead, complete all `{{placeholder}}` fields, sign, and return with the attachments listed in the checklist at the bottom of the template.

---

*Last updated: May 2026*
