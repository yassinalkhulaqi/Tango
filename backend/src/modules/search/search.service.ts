import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { SearchQueryDto, SearchType } from './dto/search.dto';

const DEFAULT_LIMIT = 5;
const MAX_LIMIT = 20;

@Injectable()
export class SearchService {
  constructor(private readonly prisma: PrismaService) {}

  /// One round trip for the three searchable sections. Every section is
  /// capped by the same (bounded) limit so a broad query cannot flood the
  /// response, and each query is ordered deterministically.
  async search(query: SearchQueryDto) {
    const q = query.q.trim();
    const limit = Math.min(query.limit ?? DEFAULT_LIMIT, MAX_LIMIT);
    const types = new Set<SearchType>(query.types ?? ['courses', 'lessons', 'users']);

    const [courses, lessons, users] = await Promise.all([
      types.has('courses')
        ? this.prisma.course.findMany({
            where: {
              published: true,
              OR: [
                { title: { contains: q, mode: 'insensitive' } },
                { description: { contains: q, mode: 'insensitive' } },
              ],
            },
            take: limit,
            orderBy: [{ featured: 'desc' }, { title: 'asc' }, { id: 'asc' }],
            select: {
              id: true,
              slug: true,
              title: true,
              level: true,
              thumbnailUrl: true,
              category: { select: { name: true } },
              _count: { select: { modules: true } },
            },
          })
        : Promise.resolve([]),
      types.has('lessons')
        ? this.prisma.lesson.findMany({
            where: {
              title: { contains: q, mode: 'insensitive' },
              module: { course: { published: true } },
            },
            take: limit,
            orderBy: [{ title: 'asc' }, { id: 'asc' }],
            select: {
              id: true,
              title: true,
              estimatedMinutes: true,
              xpReward: true,
              module: {
                select: {
                  title: true,
                  course: { select: { id: true, title: true } },
                },
              },
            },
          })
        : Promise.resolve([]),
      types.has('users')
        ? this.prisma.user.findMany({
            where: { displayName: { contains: q, mode: 'insensitive' } },
            take: limit,
            orderBy: [{ xp: 'desc' }, { id: 'asc' }],
            select: {
              id: true,
              displayName: true,
              avatarUrl: true,
              level: true,
              xp: true,
            },
          })
        : Promise.resolve([]),
    ]);

    return {
      query: q,
      courses: courses.map((course) => ({
        id: course.id,
        slug: course.slug,
        title: course.title,
        level: course.level,
        thumbnailUrl: course.thumbnailUrl,
        category: course.category.name,
        moduleCount: course._count.modules,
      })),
      lessons: lessons.map((lesson) => ({
        id: lesson.id,
        title: lesson.title,
        estimatedMinutes: lesson.estimatedMinutes,
        xpReward: lesson.xpReward,
        moduleTitle: lesson.module.title,
        courseId: lesson.module.course.id,
        courseTitle: lesson.module.course.title,
      })),
      users: users.map((user) => ({
        id: user.id,
        displayName: user.displayName,
        avatarUrl: user.avatarUrl,
        level: user.level,
        xp: user.xp,
      })),
    };
  }
}
