-- CreateIndex
CREATE INDEX "Course_published_createdAt_idx" ON "Course"("published", "createdAt");

-- CreateIndex
CREATE INDEX "SocialPost_createdAt_idx" ON "SocialPost"("createdAt");
