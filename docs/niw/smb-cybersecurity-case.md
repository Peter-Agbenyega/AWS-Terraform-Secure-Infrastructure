# The U.S. SMB Cybersecurity Case: An Evidentiary Deep Dive

## Introduction

This document provides the extended evidentiary foundation for the national importance argument advanced in `national-importance-statement.md`. Its purpose is to demonstrate, through reference to authoritative federal policy documents, government strategies, established standards frameworks, and industry research, that the cybersecurity challenge facing U.S. small and medium businesses (SMBs) is a documented, persistent, and nationally significant problem — and that scalable engineering solutions of the kind Peter Christian Agbenyega has developed are directly responsive to that challenge.

All factual claims in this document are grounded in the cited sources. Source URLs are provided for each reference to enable independent verification by USCIS adjudicators, reviewing attorneys, or other parties.

---

## I. The Federal Policy Framework: A Decade of Escalating Concern

### Executive Order 14028: Improving the Nation's Cybersecurity (May 2021)

The most significant recent federal action in cybersecurity policy is Executive Order 14028, signed by President Biden on May 12, 2021.

**Source:** Executive Order 14028 on Improving the Nation's Cybersecurity, The White House (May 12, 2021).
**URL:** https://www.whitehouse.gov/briefing-room/presidential-actions/2021/05/12/executive-order-on-improving-the-nations-cybersecurity/

Executive Order 14028 directed sweeping changes to federal cybersecurity practices and set a new standard for the relationship between the federal government and its technology supply chain. The Order's key mandates are directly relevant to the infrastructure Peter has built:

- **Section 3** directed the migration of federal agencies to cloud-based infrastructure and the adoption of Zero Trust Architecture principles. This mandate created immediate demand for compliance-ready cloud infrastructure of precisely the kind Peter's landing zone provides.

- **Section 4** mandated the establishment of baseline security standards for software sold to the federal government, and directed NIST to issue guidance on secure software development practices. This section explicitly recognized that supply chain security — including the security of tools and components used to build federal systems — is a national security concern.

- **Section 7** directed agencies to adopt endpoint detection, logging, and monitoring capabilities. These capabilities are implemented as core modules within Peter's landing zone (centralized logging via AWS CloudTrail, Config, and Security Hub).

- **Section 8** directed NIST to define critical software and develop security measures for critical software use. This provision directly elevated NIST SP 800-53 and related frameworks as the operative standards for federal cybersecurity compliance.

The EO's reach extends well beyond federal agencies. Federal contractors and subcontractors — a category that includes a large number of SMBs — must meet the security standards established under this Order to remain eligible for government work. By creating a freely available, compliance-mapped landing zone, Peter's project directly enables SMB contractors to meet these requirements without incurring the cost of a bespoke compliance engagement.

### The National Cybersecurity Strategy (March 2023)

The Biden administration's National Cybersecurity Strategy, released in March 2023, represents the most comprehensive articulation of U.S. cybersecurity policy priorities in recent history.

**Source:** National Cybersecurity Strategy, The White House (March 2023).
**URL:** https://www.whitehouse.gov/wp-content/uploads/2023/03/National-Cybersecurity-Strategy-2023.pdf

The Strategy is organized around five pillars, several of which are directly relevant to the SMB cybersecurity gap and to Peter's proposed endeavor:

**Pillar 1: Defend Critical Infrastructure.** The Strategy identifies the protection of critical infrastructure — and specifically the supply chain networks that support it — as a top national priority. SMBs are deeply embedded in critical infrastructure supply chains across sectors including manufacturing, energy, healthcare, and defense. The Strategy's call for "scalable" and "accessible" cybersecurity solutions for organizations of all sizes is a direct acknowledgment that the current market for cybersecurity services has failed to reach the SMB layer of these supply chains.

**Pillar 3: Shape Market Forces to Drive Security and Resilience.** This pillar contains the Strategy's most significant policy innovation: the explicit call to shift cybersecurity liability away from individuals and small organizations that lack the capacity to protect themselves, and toward technology developers and large platform providers who are best positioned to build security in. The Strategy states that this "rebalancing" is necessary because the current allocation of cybersecurity responsibility places unfair and unsustainable burdens on organizations — including small businesses — that cannot bear them. Open-source, security-by-default infrastructure tooling of the kind Peter has developed is a direct market response to this policy vision: it transfers the cost and expertise of security implementation from the deploying organization to the tool itself.

**Pillar 5: Forge International Partnerships.** This pillar recognizes that cybersecurity is a domain where talent and expertise, regardless of national origin, contribute to U.S. security. Skilled practitioners who advance U.S. cybersecurity capability serve the national interest whether or not they were born here.

The Strategy's Implementation Plan (released subsequently) translates these pillars into specific agency actions, several of which involve CISA and NIST — the agencies whose frameworks Peter's landing zone implements.

### The National Cyber Workforce and Education Strategy (July 2023)

The Biden administration released a companion strategy focused specifically on the human capital dimension of cybersecurity in July 2023.

**Source:** National Cyber Workforce and Education Strategy, The White House (July 2023).
**URL:** https://www.whitehouse.gov/wp-content/uploads/2023/07/NCWES-2023.07.31.pdf

This strategy acknowledges a significant and well-documented shortage of cybersecurity professionals in the United States. The shortage has direct consequences for SMBs: while large enterprises can compete for cybersecurity talent through compensation and career development opportunities, small businesses typically cannot. The result is that SMBs are disproportionately reliant on outside expertise — consultants, managed service providers, and, increasingly, open-source tooling — to meet their cybersecurity needs.

The workforce strategy's emphasis on building a "cyber-ready workforce" across all sectors implicitly acknowledges that, in the near term, engineering solutions that reduce the need for in-house cybersecurity expertise — precisely what compliance-as-code tools do — are a necessary complement to longer-term workforce development efforts. Peter's landing zone reduces the expertise barrier for secure cloud adoption, making it a practical response to the workforce gap the strategy identifies.

---

## II. The Regulatory and Standards Landscape

### NIST Special Publication 800-53 Rev. 5: Security and Privacy Controls

NIST SP 800-53 Rev. 5 is the definitive catalog of security and privacy controls for federal information systems. It is mandatory for federal agencies under the Federal Information Security Modernization Act (FISMA) and has been widely adopted by federal contractors, critical infrastructure operators, and security-conscious private-sector organizations as the benchmark for comprehensive information security programs.

**Source:** NIST Special Publication 800-53 Rev. 5, Security and Privacy Controls for Information Systems and Organizations, National Institute of Standards and Technology (September 2020).
**URL:** https://csrc.nist.gov/publications/detail/sp/800-53/rev-5/final

Rev. 5 marked a significant expansion of the framework, adding a new privacy control family and strengthening the integration between security and privacy requirements. The publication organizes controls into 20 families covering areas including access control, audit and accountability, configuration management, identification and authentication, incident response, risk assessment, system and communications protection, and supply chain risk management.

Peter's landing zone implements controls across multiple of these families through Terraform modules that are explicitly mapped to SP 800-53 Rev. 5 control identifiers in the repository's compliance documentation. This mapping enables deploying organizations to use the landing zone's deployment as direct evidence of control implementation in FISMA assessments, FedRAMP authorizations, and other compliance processes.

### NIST Cybersecurity Framework 2.0 (CSF 2.0)

NIST released version 2.0 of the Cybersecurity Framework in early 2024, representing the first major revision since the original framework was published in 2014.

**Source:** NIST Cybersecurity Framework 2.0, National Institute of Standards and Technology (February 2024).
**URL:** https://www.nist.gov/cyberframework

CSF 2.0 introduced a sixth core function — "Govern" — alongside the original five (Identify, Protect, Detect, Respond, Recover), reflecting NIST's recognition that cybersecurity must be embedded in organizational governance and risk management, not treated as a technical silo. The framework is explicitly designed to be applicable to organizations of all sizes, including small businesses, and NIST has published implementation guidance specifically for SMBs alongside the framework.

CSF 2.0's expanded scope and explicit attention to supply chain risk management (reflected in the framework's Supply Chain Risk Management category) directly reinforces the national importance argument: securing the SMB supply chain layer is a NIST priority, and tools that help SMBs implement the framework's recommended practices serve that priority.

### CISA Cross-Sector Cybersecurity Performance Goals (CPGs)

CISA published the Cross-Sector Cybersecurity Performance Goals to provide a common, prioritized set of cybersecurity practices that organizations across all sectors — regardless of size or sophistication — should implement as a baseline.

**Source:** CISA Cross-Sector Cybersecurity Performance Goals, Cybersecurity and Infrastructure Security Agency.
**URL:** https://www.cisa.gov/cross-sector-cybersecurity-performance-goals

The CPGs are deliberately structured to be achievable by resource-constrained organizations, including SMBs. They cover areas including account security, device security, data security, governance and training, and supply chain and third-party risk. The CPGs are aligned with, but simplified relative to, NIST SP 800-53 and the CIS Controls, making them an accessible entry point for organizations that have not yet implemented a comprehensive control framework.

Peter's landing zone implements technical controls that satisfy or directly support multiple CPG categories, including those related to account security (IAM hardening), data protection (encryption-at-rest and in-transit), and logging and detection (CloudTrail, Config, Security Hub). The CPG alignment of the landing zone makes it directly useful for SMBs seeking to demonstrate CPG compliance to customers, partners, or regulators.

### CIS AWS Foundations Benchmark v3.0.0

The Center for Internet Security (CIS) publishes prescriptive, technically specific security configuration benchmarks for major cloud platforms. The CIS AWS Foundations Benchmark provides detailed, control-by-control guidance for securing AWS accounts and services.

**Source:** CIS Amazon Web Services Foundations Benchmark, Center for Internet Security.
**URL:** https://www.cisecurity.org/benchmark/amazon_web_services

The Benchmark is widely used as the de facto technical standard for AWS security configuration and is referenced in CISA guidance, FedRAMP documentation, and numerous state and federal procurement requirements. Its controls cover IAM configuration, logging, monitoring, networking, and storage security.

Peter's landing zone is explicitly designed to implement and maintain compliance with the CIS AWS Foundations Benchmark v3.0.0. The repository's CI/CD pipeline validates compliance with Benchmark controls on every code change, and the compliance mapping documentation in `docs/compliance/` traces each Terraform module to the specific Benchmark controls it implements.

---

## III. The Scale and Significance of the U.S. SMB Sector

### SBA Office of Advocacy Data

The Small Business Administration's Office of Advocacy is the authoritative federal source for data on the scale and economic significance of the U.S. small business sector.

**Source:** SBA Office of Advocacy, Small Business Data and Research.
**URL:** https://advocacy.sba.gov/category/data-and-research/

The Office of Advocacy's published data establish that small businesses — defined by the SBA as firms with fewer than 500 employees — constitute the vast majority of all U.S. employer firms and employ close to half of the U.S. private-sector workforce. These are not marginal participants in the economy: they are its foundational layer, providing goods, services, and employment across every sector and geographic region.

The SBA data also establish that small businesses are heavily represented in the supply chains of larger enterprises, federal contractors, and critical infrastructure operators. When a large defense contractor builds a weapons system, deploys a satellite, or maintains a military base, it relies on hundreds or thousands of small business subcontractors for components, services, and logistics. The same pattern holds in healthcare, energy, transportation, and financial services. The cybersecurity posture of these SMB suppliers directly affects the security of the systems and organizations they serve.

### CISA Resources for Small and Medium Businesses

CISA's dedicated SMB resources acknowledge the sector's particular vulnerability and the agency's commitment to addressing it.

**Source:** CISA Small and Medium Businesses Resources, Cybersecurity and Infrastructure Security Agency.
**URL:** https://www.cisa.gov/resources-tools/audiences/small-and-medium-businesses

CISA's SMB resources include guidance on implementing the CPGs, conducting self-assessments, responding to cyber incidents, and accessing free or low-cost security tools. The existence of this dedicated resource set reflects CISA's recognition that SMBs face a unique combination of elevated threat exposure and reduced defensive capacity that requires targeted agency attention.

The guidance CISA provides is largely advisory and organizational — it tells SMBs what to do, not how to automate and validate doing it at scale. Peter's landing zone provides the technical implementation layer that translates CISA's advisory guidance into deployable, auditable infrastructure configuration.

### The Verizon Data Breach Investigations Report (DBIR)

The Verizon DBIR is among the most widely cited empirical sources on real-world cyber incidents and breach data. Published annually, it synthesizes data from thousands of confirmed incidents contributed by law enforcement agencies, private incident response firms, and Verizon's own forensic investigations.

**Source:** Verizon Data Breach Investigations Report, Verizon Business.
**URL:** https://www.verizon.com/business/resources/reports/dbir/

The DBIR documents that small and medium businesses face disproportionate cyber risk relative to their security investment capacity and that financially motivated threat actors systematically target SMBs. The report's longitudinal data across multiple years demonstrate that this is not a temporary aberration but a structural feature of the threat landscape. The DBIR's findings are cited in federal cybersecurity guidance, congressional testimony, and academic research as a reliable empirical foundation for cyber risk analysis.

---

## IV. Why a Technical Solution Is the Right Response

### The Limits of Advisory Guidance

The federal government's primary response to the SMB cybersecurity gap has, to date, been advisory: publish frameworks, issue guidance documents, and provide self-assessment tools. NIST, CISA, and the SBA have all contributed to this advisory ecosystem. This guidance is valuable, but it has a fundamental limitation: it requires the recipient organization to have sufficient internal expertise to translate advisory language into technical implementation. For many SMBs, this is precisely the capability they lack.

The National Cybersecurity Strategy's "rebalancing" pillar implicitly acknowledges this limitation by calling for a shift toward technology that is secure by default — technology that does not require end-user expertise to be deployed securely. Peter's landing zone is an example of what that shift looks like in practice for cloud infrastructure: instead of requiring an SMB to read and implement NIST SP 800-53, the landing zone implements the relevant controls automatically and validates them continuously.

### Infrastructure-as-Code as a Force Multiplier

The particular power of IaC for the SMB cybersecurity problem is its reusability. A security engineer who manually hardens a single AWS environment produces a result that benefits one organization. The same engineer who encodes that hardening as a reusable Terraform module produces a result that can benefit an unlimited number of organizations, at near-zero marginal cost per additional deployment.

This force-multiplication property means that Peter's investment in building and maintaining the landing zone produces national-scale impact from a single engineering effort. It is the same principle that underlies the federal government's investment in public goods — a dollar spent on a reusable tool that benefits thousands of organizations produces greater national return than a dollar spent on a one-time engagement that benefits one.

### Open-Source Licensing as Public Good

The Apache 2.0 license under which the repository is released ensures that the public benefit of Peter's work is not captured by any single commercial entity. Any organization — regardless of size, revenue, or access to legal resources — can use, modify, and redistribute the code. This is particularly significant for the smallest SMBs, nonprofits serving public missions, and local government entities that have the greatest need for accessible security tooling and the least ability to pay for commercial alternatives.

---

## V. Conclusion: The Intersection of Policy, Evidence, and Engineering

The case for national importance rests on a convergent body of evidence:

1. **Federal policy at the highest level** — Executive Order 14028, the National Cybersecurity Strategy, the National Cyber Workforce and Education Strategy — identifies the SMB cybersecurity deficit as a systemic national vulnerability and calls for scalable, accessible security solutions.

2. **Authoritative standards bodies** — NIST (SP 800-53 Rev. 5, CSF 2.0) and CISA (Cross-Sector CPGs) — have established the control frameworks that define what adequate cybersecurity looks like and have explicitly extended their guidance to the SMB sector.

3. **Empirical research** — the Verizon DBIR and CISA's own data — documents that SMBs face disproportionate cyber risk and are systematically underprotected.

4. **Economic data** — from the SBA Office of Advocacy — establishes that SMBs constitute the foundational layer of the U.S. economy and are deeply embedded in the supply chains of critical infrastructure operators and federal contractors.

5. **Engineering practice** — through Infrastructure-as-Code, CI/CD-integrated compliance validation, and open-source licensing — provides the mechanism by which a single expert practitioner's work can be translated into national-scale impact.

Peter Christian Agbenyega's landing zone sits at the intersection of all five of these dimensions. It is not merely a software project; it is a policy-responsive, standards-aligned, empirically motivated engineering contribution to a nationally significant problem. Its national importance, under the *Dhanasar* standard, is established by this convergence.

---

*For the full bibliography and source URLs organized by category, see `docs/niw/citations-and-references.md`.*
*For the Dhanasar prong mapping, see `docs/niw/prong-mapping.md`.*
