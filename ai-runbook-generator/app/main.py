"""
Enterprise AI Support API - Case Management & SLA Tracking

This API demonstrates enterprise-level customer support workflows for AI/ML services,
specifically designed to showcase skills needed for supporting OpenAI's enterprise customers.
"""
import os
import time
import uuid
import json
import logging
from datetime import datetime, timedelta
from typing import Dict, Any, List, Optional
from enum import Enum

from fastapi import FastAPI, HTTPException, Request, BackgroundTasks
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
from prometheus_client import Counter, Histogram, Gauge, generate_latest

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Create FastAPI app
app = FastAPI(
    title="Enterprise AI Support API",
    description="Enterprise customer support case management and SLA tracking for AI/ML services",
    version="1.0.0"
)

# Prometheus metrics for support operations
CASE_CREATED = Counter('support_cases_created_total', 'Total support cases created', ['customer_tier', 'severity'])
CASE_RESOLVED = Counter('support_cases_resolved_total', 'Total support cases resolved', ['customer_tier', 'severity'])
SLA_VIOLATIONS = Counter('support_sla_violations_total', 'Total SLA violations', ['customer_tier', 'severity'])
RESPONSE_TIME = Histogram('support_response_time_seconds', 'Time to first response', ['customer_tier', 'severity'])
ACTIVE_CASES = Gauge('support_active_cases', 'Number of active support cases', ['customer_tier', 'severity'])

# Data models
class CustomerTier(str, Enum):
    STARTUP = "startup"
    GROWTH = "growth"
    ENTERPRISE = "enterprise"
    STRATEGIC = "strategic"

class Severity(str, Enum):
    P4 = "P4"  # Low priority
    P3 = "P3"  # Medium priority
    P2 = "P2"  # High priority
    P1 = "P1"  # Critical priority

class IssueType(str, Enum):
    API_ERRORS = "api_errors"
    LATENCY = "latency"
    RATE_LIMITING = "rate_limiting"
    COMPLIANCE = "compliance"
    SECURITY = "security"
    BILLING = "billing"
    INTEGRATION = "integration"

class ResponseType(str, Enum):
    ACKNOWLEDGMENT = "acknowledgment"
    PROGRESS_UPDATE = "progress_update"
    RESOLUTION = "resolution"
    ESCALATION = "escalation"

class Customer(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    name: str
    tier: CustomerTier
    sla_multiplier: float = Field(default=1.0, description="SLA time multiplier (lower = faster)")
    dedicated_support: bool = Field(default=False)
    contact_email: str
    created_at: datetime = Field(default_factory=datetime.utcnow)

class SupportCase(BaseModel):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    customer_id: str
    customer_name: str
    customer_tier: CustomerTier
    severity: Severity
    issue_type: IssueType
    business_impact: str
    reported_by: str
    contact_email: str
    status: str = Field(default="open")
    created_at: datetime = Field(default_factory=datetime.utcnow)
    first_response_at: Optional[datetime] = None
    resolved_at: Optional[datetime] = None
    sla_deadline: Optional[datetime] = None
    escalation_level: Optional[str] = None
    responses: List[Dict[str, Any]] = Field(default_factory=list)

class CaseResponse(BaseModel):
    message: str
    response_type: ResponseType
    sla_commitment: Optional[str] = None
    internal_notes: Optional[str] = None

class EscalationRequest(BaseModel):
    escalation_reason: str
    escalation_level: str
    estimated_resolution: str

# In-memory storage (in production, use database)
customers: Dict[str, Customer] = {}
cases: Dict[str, SupportCase] = {}
playbooks: Dict[str, Dict[str, Any]] = {}

# SLA definitions based on customer tier and severity
SLA_RESPONSE_TIMES = {
    CustomerTier.STARTUP: {
        Severity.P1: timedelta(hours=4),
        Severity.P2: timedelta(hours=8),
        Severity.P3: timedelta(hours=24),
        Severity.P4: timedelta(days=3)
    },
    CustomerTier.GROWTH: {
        Severity.P1: timedelta(hours=2),
        Severity.P2: timedelta(hours=4),
        Severity.P3: timedelta(hours=12),
        Severity.P4: timedelta(days=2)
    },
    CustomerTier.ENTERPRISE: {
        Severity.P1: timedelta(minutes=15),
        Severity.P2: timedelta(hours=1),
        Severity.P3: timedelta(hours=4),
        Severity.P4: timedelta(hours=24)
    },
    CustomerTier.STRATEGIC: {
        Severity.P1: timedelta(minutes=5),
        Severity.P2: timedelta(minutes=30),
        Severity.P3: timedelta(hours=2),
        Severity.P4: timedelta(hours=12)
    }
}

# Initialize with sample data
def initialize_sample_data():
    """Initialize the system with sample enterprise customers and cases."""
    
    # Sample customers
    sample_customers = [
        Customer(
            name="Major Bank X",
            tier=CustomerTier.ENTERPRISE,
            sla_multiplier=1.0,
            dedicated_support=True,
            contact_email="cto@bankx.com"
        ),
        Customer(
            name="Federal Agency Y",
            tier=CustomerTier.STRATEGIC,
            sla_multiplier=0.5,
            dedicated_support=True,
            contact_email="cio@agency.gov"
        ),
        Customer(
            name="Tech Startup Z",
            tier=CustomerTier.GROWTH,
            sla_multiplier=1.5,
            dedicated_support=False,
            contact_email="ceo@startupz.com"
        )
    ]
    
    for customer in sample_customers:
        customers[customer.id] = customer
    
    # Sample support playbooks
    playbooks["api_incident_response"] = {
        "name": "API Incident Response",
        "customer_tiers": ["enterprise", "strategic"],
        "severity_levels": ["P1", "P2"],
        "steps": [
            "Immediate API health check",
            "Customer impact assessment",
            "Engineering team escalation",
            "Customer communication template",
            "Resolution validation"
        ]
    }
    
    playbooks["compliance_incident"] = {
        "name": "Compliance Incident Response",
        "customer_tiers": ["enterprise", "strategic", "government"],
        "severity_levels": ["P1", "P2"],
        "steps": [
            "Immediate data access suspension",
            "Legal team notification",
            "Customer communication template",
            "Compliance validation checklist",
            "Post-incident review"
        ]
    }

# Helper functions
def calculate_sla_deadline(customer_tier: CustomerTier, severity: Severity, sla_multiplier: float = 1.0) -> datetime:
    """Calculate SLA deadline based on customer tier and severity."""
    base_time = SLA_RESPONSE_TIMES[customer_tier][severity]
    adjusted_time = base_time * sla_multiplier
    return datetime.utcnow() + adjusted_time

def check_sla_compliance(case: SupportCase) -> Dict[str, Any]:
    """Check if a case is within SLA compliance."""
    if not case.sla_deadline:
        return {"compliant": True, "time_remaining": None, "violated": False}
    
    now = datetime.utcnow()
    time_remaining = case.sla_deadline - now
    
    if time_remaining.total_seconds() < 0:
        return {
            "compliant": False,
            "time_remaining": str(abs(time_remaining)),
            "violated": True,
            "violation_duration": str(abs(time_remaining))
        }
    
    return {
        "compliant": True,
        "time_remaining": str(time_remaining),
        "violated": False
    }

def generate_customer_update(case: SupportCase, update_type: str, audience: str, include_technical: bool = False) -> str:
    """Generate professional customer update based on case details."""
    
    if audience == "business_stakeholders":
        if update_type == "acknowledgment":
            return f"""Dear {case.reported_by},

We acknowledge your {case.severity} incident report regarding {case.issue_type.value.replace('_', ' ')}.

Business Impact: {case.business_impact}

Our team is actively investigating this issue and will provide updates every {get_update_frequency(case.severity)} until resolution.

SLA Commitment: {get_sla_commitment(case.customer_tier, case.severity)}

Best regards,
OpenAI Enterprise Support Team"""
        
        elif update_type == "progress_update":
            return f"""Dear {case.reported_by},

Update on your {case.severity} incident:

Current Status: Our engineering team has identified the root cause and is implementing a fix.

Expected Resolution: {get_estimated_resolution(case.severity)}

We have implemented temporary measures to minimize business impact while we resolve the underlying issue.

Next Update: {get_next_update_time()}

Best regards,
OpenAI Enterprise Support Team"""
    
    elif audience == "technical_team" and include_technical:
        return f"""Technical Update - Case {case.id}

Issue: {case.issue_type.value}
Severity: {case.severity}
Customer: {case.customer_name}

Technical Details:
- Root Cause: [Technical explanation]
- Mitigation: [Current measures]
- Resolution: [Expected fix]

Next Steps: [Technical actions required]"""
    
    return "Update template not found for specified audience and type."

def get_update_frequency(severity: Severity) -> str:
    """Get update frequency based on severity."""
    frequencies = {
        Severity.P1: "15 minutes",
        Severity.P2: "30 minutes", 
        Severity.P3: "2 hours",
        Severity.P4: "24 hours"
    }
    return frequencies.get(severity, "4 hours")

def get_sla_commitment(customer_tier: CustomerTier, severity: Severity) -> str:
    """Get SLA commitment text."""
    base_time = SLA_RESPONSE_TIMES[customer_tier][severity]
    if base_time.total_seconds() < 3600:  # Less than 1 hour
        return f"{int(base_time.total_seconds() / 60)}-minute response"
    elif base_time.total_seconds() < 86400:  # Less than 1 day
        return f"{int(base_time.total_seconds() / 3600)}-hour response"
    else:
        return f"{int(base_time.total_seconds() / 86400)}-day response"

def get_estimated_resolution(severity: Severity) -> str:
    """Get estimated resolution time."""
    estimates = {
        Severity.P1: "30 minutes",
        Severity.P2: "2 hours",
        Severity.P3: "24 hours",
        Severity.P4: "3-5 business days"
    }
    return estimates.get(severity, "24 hours")

def get_next_update_time() -> str:
    """Get next update time."""
    return (datetime.utcnow() + timedelta(minutes=30)).strftime("%Y-%m-%d %H:%M UTC")

# API endpoints
@app.on_event("startup")
async def startup_event():
    """Initialize sample data on startup."""
    initialize_sample_data()
    logger.info("Enterprise Support API initialized with sample data")

@app.get("/health")
async def health_check() -> Dict[str, str]:
    """Health check endpoint for monitoring."""
    return {
        "status": "healthy",
        "service": "Enterprise AI Support API",
        "timestamp": datetime.utcnow().isoformat()
    }

@app.get("/")
async def root() -> Dict[str, Any]:
    """Root endpoint with API information."""
    return {
        "service": "Enterprise AI Support API",
        "version": "1.0.0",
        "description": "Enterprise customer support case management and SLA tracking",
        "endpoints": {
            "health": "/health",
            "cases": "/api/cases",
            "customers": "/api/customers",
            "playbooks": "/api/playbooks",
            "metrics": "/metrics",
            "docs": "/docs"
        }
    }

# Case management endpoints
@app.post("/api/cases", status_code=201)
async def create_case(case_data: Dict[str, Any]) -> Dict[str, Any]:
    """Create a new support case."""
    
    # Extract customer information
    customer_name = case_data.get("customer_name")
    customer_tier = CustomerTier(case_data.get("customer_tier", "startup"))
    
    # Find or create customer
    customer = None
    for c in customers.values():
        if c.name == customer_name:
            customer = c
            break
    
    if not customer:
        customer = Customer(
            name=customer_name,
            tier=customer_tier,
            contact_email=case_data.get("contact_email", "unknown@example.com")
        )
        customers[customer.id] = customer
    
    # Create case
    case = SupportCase(
        customer_id=customer.id,
        customer_name=customer.name,
        customer_tier=customer.tier,
        severity=Severity(case_data.get("severity", "P3")),
        issue_type=IssueType(case_data.get("issue_type", "api_errors")),
        business_impact=case_data.get("business_impact", "Unknown"),
        reported_by=case_data.get("reported_by", "Unknown"),
        contact_email=case_data.get("contact_email", "unknown@example.com"),
        sla_deadline=calculate_sla_deadline(customer.tier, Severity(case_data.get("severity", "P3")), customer.sla_multiplier)
    )
    
    cases[case.id] = case
    
    # Update metrics
    CASE_CREATED.labels(customer_tier=customer.tier.value, severity=case.severity.value).inc()
    ACTIVE_CASES.labels(customer_tier=customer.tier.value, severity=case.severity.value).inc()
    
    logger.info(f"Created case {case.id} for {customer.name} with {case.severity} severity")
    
    return {
        "case_id": case.id,
        "status": "created",
        "sla_deadline": case.sla_deadline.isoformat(),
        "message": f"Case created successfully. SLA: {get_sla_commitment(customer.tier, case.severity)}"
    }

@app.get("/api/cases")
async def list_cases(
    status: Optional[str] = None,
    customer_tier: Optional[str] = None,
    severity: Optional[str] = None
) -> List[Dict[str, Any]]:
    """List support cases with optional filtering."""
    
    filtered_cases = []
    
    for case in cases.values():
        if status and case.status != status:
            continue
        if customer_tier and case.customer_tier.value != customer_tier:
            continue
        if severity and case.severity.value != severity:
            continue
        
        case_dict = case.dict()
        case_dict["sla_compliance"] = check_sla_compliance(case)
        filtered_cases.append(case_dict)
    
    return filtered_cases

@app.get("/api/cases/{case_id}")
async def get_case(case_id: str) -> Dict[str, Any]:
    """Get a specific support case."""
    if case_id not in cases:
        raise HTTPException(status_code=404, detail="Case not found")
    
    case = cases[case_id]
    case_dict = case.dict()
    case_dict["sla_compliance"] = check_sla_compliance(case)
    
    return case_dict

@app.post("/api/cases/{case_id}/responses")
async def add_case_response(case_id: str, response: CaseResponse) -> Dict[str, Any]:
    """Add a response to a support case."""
    if case_id not in cases:
        raise HTTPException(status_code=404, detail="Case not found")
    
    case = cases[case_id]
    
    # Set first response time if this is the first response
    if not case.first_response_at:
        case.first_response_at = datetime.utcnow()
        response_time = (case.first_response_at - case.created_at).total_seconds()
        RESPONSE_TIME.labels(customer_tier=case.customer_tier.value, severity=case.severity.value).observe(response_time)
        
        # Check SLA compliance
        sla_check = check_sla_compliance(case)
        if sla_check["violated"]:
            SLA_VIOLATIONS.labels(customer_tier=case.customer_tier.value, severity=case.severity.value).inc()
    
    # Add response
    response_data = {
        "id": str(uuid.uuid4()),
        "message": response.message,
        "response_type": response.response_type.value,
        "sla_commitment": response.sla_commitment,
        "timestamp": datetime.utcnow().isoformat(),
        "internal_notes": response.internal_notes
    }
    
    case.responses.append(response_data)
    
    logger.info(f"Added {response.response_type} response to case {case_id}")
    
    return {
        "message": "Response added successfully",
        "response_id": response_data["id"],
        "timestamp": response_data["timestamp"]
    }

@app.post("/api/cases/{case_id}/escalate")
async def escalate_case(case_id: str, escalation: EscalationRequest) -> Dict[str, Any]:
    """Escalate a support case."""
    if case_id not in cases:
        raise HTTPException(status_code=404, detail="Case not found")
    
    case = cases[case_id]
    case.escalation_level = escalation.escalation_level
    
    # Add escalation response
    escalation_response = {
        "id": str(uuid.uuid4()),
        "message": f"Case escalated to {escalation.escalation_level}. Reason: {escalation.escalation_reason}",
        "response_type": "escalation",
        "timestamp": datetime.utcnow().isoformat(),
        "internal_notes": f"Estimated resolution: {escalation.estimated_resolution}"
    }
    
    case.responses.append(escalation_response)
    
    logger.info(f"Escalated case {case_id} to {escalation.escalation_level}")
    
    return {
        "message": "Case escalated successfully",
        "escalation_level": escalation.escalation_level,
        "estimated_resolution": escalation.estimated_resolution
    }

@app.post("/api/cases/{case_id}/resolve")
async def resolve_case(case_id: str, resolution_notes: str = "") -> Dict[str, Any]:
    """Resolve a support case."""
    if case_id not in cases:
        raise HTTPException(status_code=404, detail="Case not found")
    
    case = cases[case_id]
    case.status = "resolved"
    case.resolved_at = datetime.utcnow()
    
    # Add resolution response
    resolution_response = {
        "id": str(uuid.uuid4()),
        "message": "Case resolved successfully",
        "response_type": "resolution",
        "timestamp": datetime.utcnow().isoformat(),
        "internal_notes": resolution_notes
    }
    
    case.responses.append(resolution_response)
    
    # Update metrics
    CASE_RESOLVED.labels(customer_tier=case.customer_tier.value, severity=case.severity.value).inc()
    ACTIVE_CASES.labels(customer_tier=case.customer_tier.value, severity=case.severity.value).dec()
    
    logger.info(f"Resolved case {case_id}")
    
    return {
        "message": "Case resolved successfully",
        "resolution_time": case.resolved_at.isoformat(),
        "total_duration": str(case.resolved_at - case.created_at)
    }

@app.post("/api/cases/{case_id}/generate_update")
async def generate_customer_update_endpoint(
    case_id: str,
    request: Dict[str, Any]
) -> Dict[str, Any]:
    """Generate a customer update based on case details."""
    if case_id not in cases:
        raise HTTPException(status_code=404, detail="Case not found")
    
    case = cases[case_id]
    update_type = request.get("update_type", "progress_update")
    audience = request.get("audience", "business_stakeholders")
    include_technical = request.get("include_technical_details", False)
    
    update_text = generate_customer_update(case, update_type, audience, include_technical)
    
    return {
        "case_id": case_id,
        "update_type": update_type,
        "audience": audience,
        "update_text": update_text,
        "generated_at": datetime.utcnow().isoformat()
    }

# SLA and metrics endpoints
@app.get("/api/cases/sla-status")
async def get_sla_status() -> Dict[str, Any]:
    """Get SLA compliance status for all cases."""
    sla_summary = {
        "total_cases": len(cases),
        "within_sla": 0,
        "violating_sla": 0,
        "cases_by_severity": {},
        "cases_by_tier": {}
    }
    
    for case in cases.values():
        sla_check = check_sla_compliance(case)
        
        if sla_check["compliant"]:
            sla_summary["within_sla"] += 1
        else:
            sla_summary["violating_sla"] += 1
        
        # Count by severity
        severity = case.severity.value
        if severity not in sla_summary["cases_by_severity"]:
            sla_summary["cases_by_severity"][severity] = {"total": 0, "violating": 0}
        sla_summary["cases_by_severity"][severity]["total"] += 1
        if sla_check["violated"]:
            sla_summary["cases_by_severity"][severity]["violating"] += 1
        
        # Count by tier
        tier = case.customer_tier.value
        if tier not in sla_summary["cases_by_tier"]:
            sla_summary["cases_by_tier"][tier] = {"total": 0, "violating": 0}
        sla_summary["cases_by_tier"][tier]["total"] += 1
        if sla_check["violated"]:
            sla_summary["cases_by_tier"][tier]["violating"] += 1
    
    return sla_summary

@app.get("/api/metrics/support-quality")
async def get_support_quality_metrics() -> Dict[str, Any]:
    """Get support quality metrics."""
    total_cases = len(cases)
    resolved_cases = len([c for c in cases.values() if c.status == "resolved"])
    active_cases = total_cases - resolved_cases
    
    # Calculate average response times
    response_times = []
    for case in cases.values():
        if case.first_response_at:
            response_time = (case.first_response_at - case.created_at).total_seconds()
            response_times.append(response_time)
    
    avg_response_time = sum(response_times) / len(response_times) if response_times else 0
    
    # Calculate SLA compliance rate
    sla_violations = 0
    for case in cases.values():
        sla_check = check_sla_compliance(case)
        if sla_check["violated"]:
            sla_violations += 1
    
    sla_compliance_rate = ((total_cases - sla_violations) / total_cases * 100) if total_cases > 0 else 100
    
    return {
        "total_cases": total_cases,
        "resolved_cases": resolved_cases,
        "active_cases": active_cases,
        "average_response_time_seconds": round(avg_response_time, 2),
        "sla_compliance_rate_percent": round(sla_compliance_rate, 2),
        "sla_violations": sla_violations,
        "cases_by_severity": {
            severity.value: len([c for c in cases.values() if c.severity == severity])
            for severity in Severity
        },
        "cases_by_tier": {
            tier.value: len([c for c in cases.values() if c.customer_tier == tier])
            for tier in CustomerTier
        }
    }

# Playbook management endpoints
@app.post("/api/playbooks")
async def create_playbook(playbook_data: Dict[str, Any]) -> Dict[str, Any]:
    """Create a new support playbook."""
    playbook_id = str(uuid.uuid4())
    playbooks[playbook_id] = {
        "id": playbook_id,
        **playbook_data,
        "created_at": datetime.utcnow().isoformat()
    }
    
    logger.info(f"Created playbook {playbook_id}: {playbook_data.get('name')}")
    
    return {
        "playbook_id": playbook_id,
        "message": "Playbook created successfully"
    }

@app.get("/api/playbooks")
async def list_playbooks() -> List[Dict[str, Any]]:
    """List all support playbooks."""
    return list(playbooks.values())

# Customer management endpoints
@app.get("/api/customers")
async def list_customers() -> List[Dict[str, Any]]:
    """List all customers."""
    return [customer.dict() for customer in customers.values()]

@app.put("/api/customers/{customer_id}/tier")
async def update_customer_tier(
    customer_id: str,
    tier_data: Dict[str, Any]
) -> Dict[str, Any]:
    """Update customer tier and SLA settings."""
    if customer_id not in customers:
        raise HTTPException(status_code=404, detail="Customer not found")
    
    customer = customers[customer_id]
    customer.tier = CustomerTier(tier_data["tier"])
    customer.sla_multiplier = tier_data.get("sla_multiplier", 1.0)
    customer.dedicated_support = tier_data.get("dedicated_support", False)
    
    logger.info(f"Updated customer {customer_id} to {customer.tier} tier")
    
    return {
        "message": "Customer tier updated successfully",
        "new_tier": customer.tier.value,
        "sla_multiplier": customer.sla_multiplier,
        "dedicated_support": customer.dedicated_support
    }

# Prometheus metrics endpoint
@app.get("/metrics")
async def metrics():
    """Prometheus metrics endpoint."""
    return generate_latest()

if __name__ == "__main__":
    import uvicorn
    logger.info("Starting Enterprise Support API...")
    uvicorn.run(app, host="0.0.0.0", port=8000)
