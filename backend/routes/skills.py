"""
Skills API Routes
Provides endpoints to query available skills
"""

from fastapi import APIRouter, Depends, HTTPException, Query
from typing import List, Optional
from uuid import UUID

from backend.skills import (
    skill_registry,
    get_skill,
    get_all_skills,
    get_skills_by_category,
    search_skills,
    get_user_skills,
    SkillCategory,
    SkillPermission,
)
from backend.security import verify_access_token

router = APIRouter(prefix="/api/skills", tags=["skills"])


# ============================================================================
# PUBLIC ENDPOINTS
# ============================================================================

@router.get("/", summary="Get all available skills")
async def list_skills(
    category: Optional[str] = Query(None, description="Filter by category"),
    permission: Optional[str] = Query(None, description="Filter by permission level"),
    search: Optional[str] = Query(None, description="Search query"),
):
    """
    Get all available skills with optional filtering.

    - **category**: Filter by skill category (task_management, analytics, etc.)
    - **permission**: Filter by permission level (public, authenticated, admin)
    - **search**: Search skills by name or description
    """
    try:
        if search:
            skills = search_skills(search)
        elif category:
            try:
                cat = SkillCategory(category)
                skills = get_skills_by_category(cat)
            except ValueError:
                raise HTTPException(status_code=400, detail=f"Invalid category: {category}")
        elif permission:
            try:
                perm = SkillPermission(permission)
                skills = skill_registry.get_by_permission(perm)
            except ValueError:
                raise HTTPException(status_code=400, detail=f"Invalid permission: {permission}")
        else:
            skills = get_all_skills()

        return {
            "skills": [s.to_dict() for s in skills],
            "total": len(skills)
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{skill_id}", summary="Get a specific skill")
async def get_skill_by_id(skill_id: str):
    """
    Get details of a specific skill by ID.

    - **skill_id**: The unique identifier of the skill
    """
    skill = get_skill(skill_id)
    if not skill:
        raise HTTPException(status_code=404, detail=f"Skill not found: {skill_id}")

    return skill.to_dict()


# ============================================================================
# AUTHENTICATED ENDPOINTS
# ============================================================================

@router.get("/user/available", summary="Get skills available to current user")
async def get_user_available_skills(
    authorization: str = Depends(lambda: None)
):
    """
    Get all skills available to the current user based on their authentication status.

    - If authenticated: Returns public + authenticated skills
    - If not authenticated: Returns only public skills
    """
    try:
        # Try to verify token
        if authorization and authorization.startswith("Bearer "):
            token = authorization[7:]
            user_id = verify_access_token(token)
            if user_id:
                # Authenticated user
                skills = get_user_skills("authenticated")
                return {
                    "skills": [s.to_dict() for s in skills],
                    "total": len(skills),
                    "user_role": "authenticated"
                }
    except:
        pass

    # Public/unauthenticated user
    skills = get_user_skills("public")
    return {
        "skills": [s.to_dict() for s in skills],
        "total": len(skills),
        "user_role": "public"
    }


@router.get("/categories/list", summary="Get all skill categories")
async def list_categories():
    """
    Get all available skill categories.
    """
    return {
        "categories": [
            {
                "id": cat.value,
                "name": cat.value.replace("_", " ").title(),
                "skills_count": len(get_skills_by_category(cat))
            }
            for cat in SkillCategory
        ]
    }


@router.get("/permissions/list", summary="Get all permission levels")
async def list_permissions():
    """
    Get all available permission levels.
    """
    return {
        "permissions": [
            {
                "id": perm.value,
                "name": perm.value.title(),
                "description": _get_permission_description(perm),
                "skills_count": len(skill_registry.get_by_permission(perm))
            }
            for perm in SkillPermission
        ]
    }


# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

def _get_permission_description(permission: SkillPermission) -> str:
    """Get human-readable description for permission level"""
    descriptions = {
        SkillPermission.PUBLIC: "Available to everyone",
        SkillPermission.AUTHENTICATED: "Requires user authentication",
        SkillPermission.ADMIN: "Restricted to administrators only"
    }
    return descriptions.get(permission, "Unknown permission level")


# ============================================================================
# ADMIN ENDPOINTS (Future)
# ============================================================================

# TODO: Add admin endpoints for:
# - Creating custom skills
# - Enabling/disabling skills
# - Skill usage analytics
