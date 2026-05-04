# National Importance Statement

## Proposed Endeavor

A reusable, security-hardened AWS landing zone implementing NIST SP 800-53 Rev. 5 and CIS AWS Foundations Benchmark v3.0.0 controls, designed to lower the cost of cyber-compliance for U.S. small and medium businesses — a population that CISA, NIST, and the National Cybersecurity Strategy explicitly identify as systemically under-protected.

---

## I. The U.S. SMB Cybersecurity Gap: A Documented National Problem

The United States faces a structural cybersecurity vulnerability concentrated in its small and medium business sector. Small businesses are not peripheral actors in the U.S. economy: according to the Small Business Administration (SBA) Office of Advocacy, small businesses represent the overwhelming majority of all U.S. employer firms and employ nearly half of the private-sector workforce (SBA Office of Advocacy, *Small Business Facts*, https://advocacy.sba.gov/category/data-and-research/). These businesses collectively form the connective tissue of national supply chains, supporting federal contractors, critical infrastructure operators, and large enterprise customers alike.

Despite their economic centrality, SMBs are among the least-protected participants in the digital economy. The Cybersecurity and Infrastructure Security Agency (CISA) maintains a dedicated set of resources and guidance for small businesses, acknowledging that this sector faces cyber threats disproportionate to its defensive capacity (CISA Small Business Resources, https://www.cisa.gov/resources-tools/audiences/small-and-medium-businesses). CISA's guidance explicitly recognizes that SMBs frequently lack the in-house expertise, tooling, and budget to implement even foundational cyber hygiene.

The annual Verizon Data Breach Investigations Report (DBIR) — one of the most widely cited empirical studies of real-world cyber incidents — documents that small and medium businesses face disproportionate cyber risk relative to their security investment capacity, and that financially motivated attacks targeting this sector are persistent and prevalent across industry verticals (Verizon DBIR, https://www.verizon.com/business/resources/reports/dbir/). The DBIR's longitudinal data make clear that the SMB cyber gap is not a temporary or localized phenomenon: it is a chronic, systemic condition of the U.S. digital economy.

At the highest level of national policy, the Biden administration's **National Cybersecurity Strategy** (March 2023) directly addressed this imbalance. The Strategy's Strategic Objective 1.5 calls for scaling cybersecurity services and guidance to underserved communities, including small businesses, and its "rebalancing" pillar explicitly proposes shifting security responsibility away from individual end users and organizations least capable of bearing it, toward technology providers and market actors with greater resources and leverage (National Cybersecurity Strategy, https://www.whitehouse.gov/wp-content/uploads/2023/03/National-Cybersecurity-Strategy-2023.pdf). In practice, this policy vision — shifting the burden upstream — requires the creation and widespread adoption of secure-by-default technology platforms that organizations can deploy without deep security expertise.

Peter Christian Agbenyega's proposed endeavor is a direct, concrete implementation of that policy vision.

---

## II. How Infrastructure-as-Code with Embedded Compliance Lowers the Cost of Secure Cloud Adoption

Cloud computing has become the dominant model for SMB IT infrastructure. However, the migration of business operations to cloud platforms does not automatically confer security. Default cloud configurations are frequently permissive, and the process of hardening a cloud environment to meet federal frameworks such as NIST SP 800-53 or industry benchmarks such as the CIS AWS Foundations Benchmark requires specialized expertise that most SMBs cannot afford to retain in-house.

Infrastructure-as-Code (IaC) — the practice of defining and managing cloud infrastructure through machine-readable configuration files rather than manual console operations — fundamentally changes this calculus when the code is written with compliance embedded from the start. Rather than requiring each organization to independently assess its cloud configuration against hundreds of controls, a well-designed IaC landing zone encodes those control implementations once and makes them reusable by any organization that deploys the code. This is the architectural principle underlying Peter's proposed endeavor.

The economic advantage of this approach is significant. Compliance with NIST SP 800-53 Rev. 5, which governs federal information systems and is increasingly adopted by government contractors and critical infrastructure operators, involves more than 1,000 individual control statements across 20 control families (NIST SP 800-53 Rev. 5, https://csrc.nist.gov/publications/detail/sp/800-53/rev-5/final). Manual implementation and documentation of these controls is a multi-month engagement for a dedicated security team — a resource profile that is simply unavailable to most SMBs. An IaC module that pre-implements and documents these controls converts a multi-month consulting engagement into a deployment exercise.

Similarly, the CIS AWS Foundations Benchmark v3.0.0 (https://www.cisecurity.org/benchmark/amazon_web_services) provides prescriptive, technically specific guidance for securing AWS accounts and services. Embedding the Benchmark's recommendations as Terraform modules — with automated validation through static analysis tools integrated into CI/CD pipelines — means that every infrastructure deployment is tested against the Benchmark before it reaches production. This shifts compliance from a periodic audit activity to a continuous, automated engineering discipline.

The CISA Cross-Sector Cybersecurity Performance Goals (CPGs) (https://www.cisa.gov/cross-sector-cybersecurity-performance-goals), published to provide a common, prioritized set of baseline cybersecurity practices for organizations of all sizes, align closely with the control categories implemented in Peter's landing zone. By designing to the CPGs, the project ensures that its compliance posture is directly relevant to CISA's own recommendations for the SMB sector.

---

## III. How This Specific Project Advances the National Endeavor

The repository `AWS-Terraform-Secure-Infrastructure` is not a theoretical framework or a white paper. It is a production-quality, deployable engineering artifact. Its key components and their relationship to the national importance argument are as follows:

**Terraform Modules with Embedded Security Controls.** The repository's module library encodes security configurations for core AWS services — identity and access management, network architecture, logging and monitoring, encryption, and configuration management — in a manner that is directly traceable to NIST SP 800-53 Rev. 5 control identifiers. This traceability is documented in the repository's compliance mapping matrices (see `docs/compliance/`), enabling any deploying organization to produce audit-ready documentation with minimal additional effort.

**Automated Compliance Validation via CI/CD.** The repository integrates `tfsec`, `checkov`, and `terrascan` into its continuous integration pipeline. These static analysis tools evaluate every proposed infrastructure change against known misconfiguration patterns before deployment, enforcing security controls at the code review stage rather than relying on post-deployment audits. This engineering discipline reflects the "secure by design" principle that NIST and CISA have made central to their guidance for cloud security.

**Architecture Decision Records (ADRs).** The repository's `docs/adr/` directory documents the security rationale behind key architectural choices. These records serve both as institutional memory for the project and as evidence of deliberate, expert security engineering — a quality that USCIS adjudicators and courts have recognized as distinguishing substantive technical contributions from routine professional work.

**Open-Source Apache 2.0 License.** By releasing the project under the Apache 2.0 license, Peter makes it freely available to the U.S. SMBs, nonprofits, and government contractors who are the intended beneficiaries. There is no paywall, subscription, or vendor lock-in. Any organization with access to an AWS account can deploy the landing zone and inherit its compliance posture. This licensing choice directly implements the National Cybersecurity Strategy's vision of accessible, scalable security for underserved communities.

**Compliance Mapping Documentation.** The repository's `docs/compliance/` directory contains explicit, control-by-control mappings between the Terraform modules and the requirements of NIST SP 800-53 Rev. 5 and the CIS AWS Foundations Benchmark. These mappings are the documentary bridge between the engineering artifact and the regulatory frameworks that govern federal contractors and critical infrastructure operators, many of whom are served by SMB subcontractors in the national supply chain.

---

## IV. Why This Is a Matter of National Scope

The national importance of Peter's endeavor rests on the intersection of two well-documented facts: the scale of the SMB sector in the U.S. economy, and the documented insufficiency of SMB cybersecurity postures relative to the threats they face.

On the first point, the SBA Office of Advocacy's published data (https://advocacy.sba.gov/category/data-and-research/) establishes that small businesses constitute the vast majority of all U.S. employer firms. This is not a marginal segment of the economy — it is the foundational layer on which larger enterprises, federal agencies, and critical infrastructure operators depend for goods, services, and operational continuity.

On the second point, federal policy at the highest levels — the National Cybersecurity Strategy, Executive Order 14028 on Improving the Nation's Cybersecurity (https://www.whitehouse.gov/briefing-room/presidential-actions/2021/05/12/executive-order-on-improving-the-nations-cybersecurity/), and CISA's Cross-Sector CPGs — consistently identifies the SMB sector's cybersecurity deficit as a systemic national risk, not merely a business problem for individual companies.

When an SMB supplier to a defense contractor is compromised, the impact does not stop at the SMB's boundary. Supply chain attacks — a category that federal policy has elevated to a top-tier national security concern following a series of high-profile incidents — exploit exactly this interconnection. Hardening the SMB layer of the supply chain is therefore a national security imperative, and any scalable, accessible tool that advances SMB cybersecurity posture directly serves that imperative.

Peter's landing zone addresses this need at scale: because it is reusable, open-source, and compliance-mapped, a single engineering investment by one expert practitioner can improve the security posture of an unbounded number of organizations. This is the characteristic of the endeavor that gives it national scope rather than merely local or employer-specific impact. It is the difference between a security engagement that benefits one client and a public good that benefits the sector.

---

## Conclusion

The proposed endeavor — a security-hardened, compliance-mapped, open-source AWS landing zone — directly addresses a cybersecurity gap that the U.S. government has identified as a systemic national vulnerability. It does so through a reusable engineering artifact that lowers the cost of secure cloud adoption for the U.S. SMB sector, aligns with federal policy priorities articulated in the National Cybersecurity Strategy and Executive Order 14028, and implements standards mandated or recommended by NIST, CISA, and the Center for Internet Security. The endeavor has substantial merit as a cybersecurity engineering contribution and national importance by virtue of the sector it serves and the scale at which it can be deployed. Peter Christian Agbenyega is the author, architect, and ongoing maintainer of this work, and his continued presence in the United States to develop, maintain, and disseminate this resource serves the national interest.

---

*For citations and source URLs, see `docs/niw/citations-and-references.md`.*
*For Dhanasar prong mapping, see `docs/niw/prong-mapping.md`.*
